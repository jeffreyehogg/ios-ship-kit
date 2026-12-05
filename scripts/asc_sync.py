#!/usr/bin/env python3
"""
Zero-dependency App Store Connect API v1 Sync Tool for iOS Ship Kit.

Uses stock macOS Python 3 + `openssl` for ES256 JWT signing (no pip installs required).

Credentials are read from environment variables or `.env.asc` in the repo root:
  ASC_ISSUER_ID  - App Store Connect Issuer ID (UUID)
  ASC_KEY_ID     - API Key ID (10 chars)
  ASC_KEY_PATH   - Path to AuthKey_<KEY_ID>.p8
  ASC_BUNDLE_ID  - App Bundle ID (falls back to APP_STORE.md)
  ASC_LOCALE     - Locale (default: en-US)

Usage:
  python3 scripts/asc_sync.py --setup
  python3 scripts/asc_sync.py --dry-run
  python3 scripts/asc_sync.py --check-auth
  python3 scripts/asc_sync.py --status
  python3 scripts/asc_sync.py --sync-metadata
  python3 scripts/asc_sync.py --upload-screenshots
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

def resolve_root(repo_arg: str | None) -> pathlib.Path:
    if repo_arg:
        return pathlib.Path(repo_arg).expanduser().resolve()
    cwd = pathlib.Path.cwd()
    if (cwd / "APP_STORE.md").exists():
        return cwd
    return pathlib.Path(__file__).resolve().parent.parent


ROOT = pathlib.Path(__file__).resolve().parent.parent
API_BASE = "https://api.appstoreconnect.apple.com/v1"

# Map filename prefix -> App Store Connect screenshotDisplayType
# Note: Apple's APP_IPHONE_67 slot accepts 6.9" (1320x2868) and 6.7" (1290x2796) and auto-scales
# to smaller iPhones. APP_IPHONE_65 requires 1284x2778 or 1242x2688.
DISPLAY_TYPE_MAP = {
    "6.9_inch": "APP_IPHONE_67",
    "6.5_inch": "APP_IPHONE_65",
    "6.3_inch": "APP_IPHONE_61",
}


def load_env_file() -> None:
    kit_root = pathlib.Path(__file__).resolve().parent.parent
    candidates = [
        ROOT / ".env.asc",
        pathlib.Path.home() / ".appstoreconnect" / ".env.asc",
        kit_root / ".env.asc",
    ]
    for env_path in candidates:
        if not env_path.exists():
            continue
        for raw_line in env_path.read_text(encoding="utf-8").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            val = val.strip().strip('"').strip("'")
            if val:
                os.environ.setdefault(key.strip(), val)


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_p1363(der_sig: bytes, key_size: int = 32) -> bytes:
    """Convert ASN.1 DER ECDSA signature (SEQUENCE { INTEGER r, INTEGER s }) to raw r||s (64 bytes for P-256)."""
    idx = 0
    if der_sig[idx] != 0x30:
        raise ValueError("Invalid DER signature: missing SEQUENCE tag")
    idx += 1
    seq_len = der_sig[idx]
    idx += 1
    if seq_len & 0x80:
        num_len_bytes = seq_len & 0x7F
        idx += num_len_bytes

    def read_int() -> bytes:
        nonlocal idx
        if der_sig[idx] != 0x02:
            raise ValueError("Invalid DER signature: missing INTEGER tag")
        idx += 1
        int_len = der_sig[idx]
        idx += 1
        raw = der_sig[idx : idx + int_len]
        idx += int_len
        # Strip leading 0x00 sign padding, then left-pad to key_size
        raw = raw.lstrip(b"\x00")
        if len(raw) > key_size:
            raise ValueError(f"ECDSA integer larger than {key_size} bytes")
        return raw.rjust(key_size, b"\x00")

    r = read_int()
    s = read_int()
    return r + s


def generate_jwt(issuer_id: str, key_id: str, key_path: str) -> str:
    now = int(time.time())
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    payload = {
        "iss": issuer_id,
        "iat": now,
        "exp": now + 1200,  # Max 20 minutes per Apple spec
        "aud": "appstoreconnect-v1",
    }
    signing_input = f"{b64url(json.dumps(header, separators=(',', ':')).encode())}.{b64url(json.dumps(payload, separators=(',', ':')).encode())}"

    proc = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing_input.encode("ascii"),
        capture_output=True,
        check=True,
    )
    raw_sig = der_to_p1363(proc.stdout, key_size=32)
    return f"{signing_input}.{b64url(raw_sig)}"


def parse_app_store_md() -> dict[str, str]:
    md_path = ROOT / "APP_STORE.md"
    if not md_path.exists():
        raise FileNotFoundError(f"APP_STORE.md not found at {md_path}")
    md = md_path.read_text(encoding="utf-8")

    def section(heading: str) -> str:
        m = re.search(rf"^###\s+{re.escape(heading)}\b.*?```(?:text)?\n(.*?)\n```", md, re.M | re.S)
        return m.group(1).strip() if m else ""

    def table(field: str) -> str:
        m = re.search(rf"\|\s*\*\*{re.escape(field)}\*\*[^|]*\|\s*`([^`]+)`", md)
        if m:
            return m.group(1).strip()
        m2 = re.search(rf"\|\s*\*\*{re.escape(field)}\*\*[^|]*\|\s*([^|\n]+)", md)
        return re.sub(r"\s*\*.*?\*\s*$", "", m2.group(1)).strip() if m2 else ""

    return {
        "appName": table("App Name"),
        "bundleId": table("Bundle ID"),
        "version": table("Current Version"),
        "supportUrl": table("Support URL"),
        "marketingUrl": table("Marketing URL"),
        "privacyPolicyUrl": table("Privacy Policy URL"),
        "subtitle": section("Subtitle"),
        "promotionalText": section("Promotional Text"),
        "keywords": section("Keywords"),
        "description": section("Description"),
        "whatsNew": section("What's New"),
    }


class ASCClient:
    def __init__(self, token: str):
        self.token = token

    def request(self, method: str, path_or_url: str, body: dict[str, Any] | None = None) -> dict[str, Any]:
        url = path_or_url if path_or_url.startswith("http") else f"{API_BASE}{path_or_url}"
        data = json.dumps(body).encode("utf-8") if body is not None else None
        req = urllib.request.Request(url, data=data, method=method)
        req.add_header("Authorization", f"Bearer {self.token}")
        req.add_header("Accept", "application/json")
        if data is not None:
            req.add_header("Content-Type", "application/json")

        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                raw = resp.read()
                return json.loads(raw.decode("utf-8")) if raw else {}
        except urllib.error.HTTPError as err:
            detail = err.read().decode("utf-8", errors="replace")
            raise RuntimeError(f"ASC API {method} {url} failed ({err.code}): {detail}") from err

    def get_app(self, bundle_id: str) -> dict[str, Any]:
        q = urllib.parse.urlencode({"filter[bundleId]": bundle_id})
        res = self.request("GET", f"/apps?{q}")
        items = res.get("data", [])
        if not items:
            raise RuntimeError(f"No app found in App Store Connect with bundleId '{bundle_id}'.")
        return items[0]

    def get_editable_version(self, app_id: str) -> dict[str, Any] | None:
        res = self.request("GET", f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=5")
        editable_states = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "WAITING_FOR_REVIEW"}
        for v in res.get("data", []):
            if v.get("attributes", {}).get("appStoreState") in editable_states:
                return v
        return None


def get_credentials(bundle_fallback: str) -> tuple[str, str, str, str, str]:
    issuer_id = os.environ.get("ASC_ISSUER_ID", "").strip()
    key_id = os.environ.get("ASC_KEY_ID", "").strip()
    key_path = os.environ.get("ASC_KEY_PATH", "").strip()
    bundle_id = os.environ.get("ASC_BUNDLE_ID", "").strip() or bundle_fallback
    locale = os.environ.get("ASC_LOCALE", "en-US").strip() or "en-US"

    missing = [k for k, v in [("ASC_ISSUER_ID", issuer_id), ("ASC_KEY_ID", key_id), ("ASC_KEY_PATH", key_path)] if not v]
    if missing:
        raise RuntimeError(
            f"Missing App Store Connect credentials: {', '.join(missing)}.\n"
            "Copy .env.asc.example to .env.asc and fill in your API key details (see guides/app-store-connect-api.md)."
        )
    if not pathlib.Path(key_path).exists():
        raise RuntimeError(f"ASC_KEY_PATH does not exist: {key_path}")
    return issuer_id, key_id, key_path, bundle_id, locale


def cmd_dry_run(meta: dict[str, str], locale: str) -> None:
    print("=== App Store Connect Sync (Dry Run) ===")
    print(f"Bundle ID: {meta['bundleId']} | Target Version: {meta['version']} | Locale: {locale}\n")
    version_payload = {
        "description": meta["description"],
        "keywords": meta["keywords"],
        "promotionalText": meta["promotionalText"],
        "whatsNew": meta["whatsNew"],
        "marketingUrl": meta["marketingUrl"],
        "supportUrl": meta["supportUrl"],
    }
    app_info_payload = {
        "subtitle": meta["subtitle"],
        "privacyPolicyUrl": meta["privacyPolicyUrl"],
    }
    print("App Store Version Localization payload:")
    print(json.dumps(version_payload, indent=2))
    print("\nApp Info Localization payload:")
    print(json.dumps(app_info_payload, indent=2))

    shot_dir = ROOT / "Screenshots_AppStore"
    pngs = sorted(p.name for p in shot_dir.glob("*.png")) if shot_dir.exists() else []
    print(f"\nScreenshots detected in Screenshots_AppStore/: {len(pngs)}")
    for name in pngs:
        print(f"  - {name}")


def cmd_status(client: ASCClient, bundle_id: str) -> None:
    app = client.get_app(bundle_id)
    app_id = app["id"]
    print(f"App: {app['attributes'].get('name')} ({bundle_id}) — ID: {app_id}\n")

    versions = client.request("GET", f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=5").get("data", [])
    print("Recent App Store Versions:")
    for v in versions:
        a = v["attributes"]
        print(f"  - v{a.get('versionString')} | state={a.get('appStoreState')} | created={a.get('createdDate', '')[:10]}")

    builds = client.request("GET", f"/builds?filter[app]={app_id}&sort=-uploadedDate&limit=5").get("data", [])
    print("\nLatest Builds (Xcode Cloud / TestFlight):")
    for b in builds:
        a = b["attributes"]
        print(f"  - Build {a.get('version')} | processing={a.get('processingState')} | uploaded={a.get('uploadedDate', '')[:19]}")


def cmd_sync_metadata(client: ASCClient, meta: dict[str, str], bundle_id: str, locale: str) -> None:
    app = client.get_app(bundle_id)
    app_id = app["id"]
    version = client.get_editable_version(app_id)
    if not version:
        raise RuntimeError(
            "No editable iOS App Store Version found (e.g., PREPARE_FOR_SUBMISSION). "
            "Create a new version in App Store Connect first."
        )

    ver_id = version["id"]
    ver_str = version["attributes"].get("versionString")
    print(f"Updating App Store Version v{ver_str} (id={ver_id}, locale={locale})...")

    # 1. Update App Store Version Localization
    locs = client.request("GET", f"/appStoreVersions/{ver_id}/appStoreVersionLocalizations").get("data", [])
    loc = next((l for l in locs if l["attributes"].get("locale") == locale), None)
    if not loc:
        raise RuntimeError(f"Locale '{locale}' not found on version v{ver_str}.")

    ver_attrs = {
        k: v
        for k, v in {
            "description": meta["description"],
            "keywords": meta["keywords"],
            "promotionalText": meta["promotionalText"],
            "whatsNew": meta["whatsNew"] if ver_str not in {"1.0", "1.0.0"} else None,
            "marketingUrl": meta["marketingUrl"] or None,
            "supportUrl": meta["supportUrl"] or None,
        }.items()
        if v is not None
    }
    client.request(
        "PATCH",
        f"/appStoreVersionLocalizations/{loc['id']}",
        {"data": {"type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": ver_attrs}},
    )
    print("  ✓ Updated Description, Keywords, Promotional Text, URLs" + (" & What's New" if "whatsNew" in ver_attrs else ""))

    # 2. Update App Info Localization (Subtitle, Privacy Policy URL)
    app_infos = client.request("GET", f"/apps/{app_id}/appInfos").get("data", [])
    editable_info = next((i for i in app_infos if i["attributes"].get("appStoreState") != "READY_FOR_SALE"), app_infos[0] if app_infos else None)
    if editable_info:
        info_locs = client.request("GET", f"/appInfos/{editable_info['id']}/appInfoLocalizations").get("data", [])
        info_loc = next((l for l in info_locs if l["attributes"].get("locale") == locale), None)
        if info_loc:
            info_attrs = {
                k: v
                for k, v in {
                    "subtitle": meta["subtitle"] or None,
                    "privacyPolicyUrl": meta["privacyPolicyUrl"] or None,
                }.items()
                if v is not None
            }
            client.request(
                "PATCH",
                f"/appInfoLocalizations/{info_loc['id']}",
                {"data": {"type": "appInfoLocalizations", "id": info_loc["id"], "attributes": info_attrs}},
            )
            print("  ✓ Updated Subtitle & Privacy Policy URL")


def upload_single_screenshot(client: ASCClient, set_id: str, png_path: pathlib.Path) -> None:
    data = png_path.read_bytes()
    md5_hex = hashlib.md5(data).hexdigest()

    # Step 1: Reserve screenshot slot
    reserved = client.request(
        "POST",
        "/appScreenshots",
        {
            "data": {
                "type": "appScreenshots",
                "attributes": {"fileSize": len(data), "fileName": png_path.name},
                "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}},
            }
        },
    )["data"]
    shot_id = reserved["id"]

    # Step 2: Upload binary chunks to pre-signed URLs
    for op in reserved["attributes"].get("uploadOperations", []):
        chunk = data[op["offset"] : op["offset"] + op["length"]]
        req = urllib.request.Request(op["url"], data=chunk, method=op["method"])
        for h in op.get("requestHeaders", []):
            req.add_header(h["name"], h["value"])
        with urllib.request.urlopen(req, timeout=60):
            pass

    # Step 3: Commit upload with MD5 checksum
    client.request(
        "PATCH",
        f"/appScreenshots/{shot_id}",
        {
            "data": {
                "type": "appScreenshots",
                "id": shot_id,
                "attributes": {"sourceFileChecksum": md5_hex, "uploaded": True},
            }
        },
    )


def cmd_upload_screenshots(client: ASCClient, bundle_id: str, locale: str, replace: bool = False) -> None:
    shot_dir = ROOT / "Screenshots_AppStore"
    if not shot_dir.exists():
        raise RuntimeError("Screenshots_AppStore/ directory not found.")

    app = client.get_app(bundle_id)
    version = client.get_editable_version(app["id"])
    if not version:
        raise RuntimeError("No editable iOS App Store Version found.")

    locs = client.request("GET", f"/appStoreVersions/{version['id']}/appStoreVersionLocalizations").get("data", [])
    loc = next((l for l in locs if l["attributes"].get("locale") == locale), None)
    if not loc:
        raise RuntimeError(f"Locale '{locale}' not found.")

    existing_sets = client.request("GET", f"/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets").get("data", [])
    sets_by_type = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in existing_sets}

    for prefix, display_type in DISPLAY_TYPE_MAP.items():
        files = sorted(shot_dir.glob(f"{prefix}_*.png"))
        if not files:
            continue
        set_id = sets_by_type.get(display_type)
        if not set_id:
            created = client.request(
                "POST",
                "/appScreenshotSets",
                {
                    "data": {
                        "type": "appScreenshotSets",
                        "attributes": {"screenshotDisplayType": display_type},
                        "relationships": {
                            "appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}
                        },
                    }
                },
            )["data"]
            set_id = created["id"]
        elif replace:
            old_shots = client.request("GET", f"/appScreenshotSets/{set_id}/appScreenshots").get("data", [])
            for old in old_shots:
                client.request("DELETE", f"/appScreenshots/{old['id']}")
            if old_shots:
                print(f"  Cleared {len(old_shots)} existing screenshot(s) in {display_type}")

        print(f"Uploading {len(files)} screenshot(s) for {prefix} ({display_type})...")
        for f in files:
            upload_single_screenshot(client, set_id, f)
            print(f"  ✓ Uploaded {f.name}")


def cmd_setup() -> None:
    print("=== App Store Connect API Setup (Optional One-Time Config) ===\n")
    print("1. Open: https://appstoreconnect.apple.com/access/integrations/api")
    print("2. Click 'Team Keys' -> '+' -> Name: 'iOS Ship Kit' -> Access: 'App Manager' -> Generate.")
    print("3. Download the AuthKey_<KEY_ID>.p8 file (saved to ~/Downloads) and copy your Issuer ID.\n")

    asc_dir = pathlib.Path.home() / ".appstoreconnect"
    asc_dir.mkdir(parents=True, exist_ok=True)
    os.chmod(asc_dir, 0o700)

    # Auto-detect AuthKey_*.p8 in ~/.appstoreconnect or ~/Downloads
    found_keys = sorted(
        list(asc_dir.glob("AuthKey_*.p8")) + list((pathlib.Path.home() / "Downloads").glob("AuthKey_*.p8")),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    default_key = str(found_keys[0]) if found_keys else ""
    prompt_key = f"Path to your .p8 file (or drag & drop it here) [{default_key}]: " if default_key else "Path to your .p8 file (drag & drop it here): "
    raw_key_path = input(prompt_key).strip().strip("'").strip('"') or default_key
    src_key = pathlib.Path(raw_key_path).expanduser().resolve()
    if not src_key.exists():
        raise RuntimeError(f"Key file not found: {src_key}")

    dest_key = asc_dir / src_key.name
    if src_key != dest_key:
        shutil.copy2(src_key, dest_key)
        print(f"  ✓ Copied key to {dest_key}")
    os.chmod(dest_key, 0o600)

    # Auto-extract 10-char Key ID from AuthKey_<KEY_ID>.p8 if present
    m_key = re.search(r"AuthKey_([A-Za-z0-9]+)\.p8$", dest_key.name)
    default_key_id = m_key.group(1) if m_key else ""
    key_id = input(f"Key ID [{default_key_id}]: ").strip() or default_key_id
    if not key_id:
        raise RuntimeError("Key ID is required.")

    issuer_id = input("Issuer ID (UUID from top of Team Keys page): ").strip()
    if not issuer_id:
        raise RuntimeError("Issuer ID is required.")

    env_path = asc_dir / ".env.asc"
    env_path.write_text(
        "# Global App Store Connect API credentials (shared across all iOS repos)\n"
        f"ASC_ISSUER_ID={issuer_id}\n"
        f"ASC_KEY_ID={key_id}\n"
        f"ASC_KEY_PATH={dest_key}\n"
        "ASC_BUNDLE_ID=\n"
        "ASC_LOCALE=en-US\n",
        encoding="utf-8",
    )
    os.chmod(env_path, 0o600)
    print(f"\n✓ Saved secure global config to {env_path} (chmod 600).")
    print("  This works across all your iOS repos automatically (Bundle ID is read from each repo's APP_STORE.md).")
    print("\nTry it now:")
    print("  python3 scripts/asc_sync.py --repo /path/to/your-app --status")


def main() -> int:
    global ROOT
    parser = argparse.ArgumentParser(description="Zero-dependency App Store Connect API Sync")
    parser.add_argument("--setup", action="store_true", help="Interactive one-time setup wizard for ~/.appstoreconnect/.env.asc")
    parser.add_argument("--repo", help="Path to target iOS repo (defaults to CWD if APP_STORE.md exists, else kit root)")
    parser.add_argument("--dry-run", action="store_true", help="Parse APP_STORE.md and preview payloads without API writes")
    parser.add_argument("--check-auth", action="store_true", help="Verify ES256 JWT auth and fetch app record")
    parser.add_argument("--status", action="store_true", help="Show App Store versions and latest Xcode Cloud builds")
    parser.add_argument("--sync-metadata", action="store_true", help="Push copy from APP_STORE.md to App Store Connect")
    parser.add_argument("--upload-screenshots", action="store_true", help="Upload Screenshots_AppStore/*.png to App Store Connect")
    parser.add_argument("--replace-screenshots", action="store_true", help="Delete existing screenshots in each set before uploading")
    parser.add_argument("--locale", default=None, help="Localization code (default: en-US)")
    args = parser.parse_args()

    if args.setup:
        cmd_setup()
        return 0

    ROOT = resolve_root(args.repo)
    load_env_file()
    if not args.locale:
        args.locale = os.environ.get("ASC_LOCALE", "en-US")

    meta = parse_app_store_md()

    if args.dry_run or not any([args.check_auth, args.status, args.sync_metadata, args.upload_screenshots]):
        cmd_dry_run(meta, args.locale)
        return 0

    issuer_id, key_id, key_path, bundle_id, locale = get_credentials(meta["bundleId"])
    locale = args.locale or locale
    token = generate_jwt(issuer_id, key_id, key_path)
    client = ASCClient(token)

    if args.check_auth:
        app = client.get_app(bundle_id)
        print(f"✓ Authenticated! Found app '{app['attributes'].get('name')}' (id={app['id']}, bundleId={bundle_id})")
    if args.status:
        cmd_status(client, bundle_id)
    if args.sync_metadata:
        cmd_sync_metadata(client, meta, bundle_id, locale)
    if args.upload_screenshots:
        cmd_upload_screenshots(client, bundle_id, locale, replace=args.replace_screenshots)

    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
