#!/usr/bin/env python3
"""
Zero-dependency App Store Preflight Validator for iOS Ship Kit.
Checks:
  1. APP_STORE.md metadata character limits & keyword hygiene
  2. App Store Review Guideline 2.3.7 (no pricing terms in App Name/Subtitle/Keywords/Promo/What's New)
  3. project.yml multi-target MARKETING_VERSION consistency & Team ID readiness
  4. PrivacyInfo.xcprivacy presence, AppIcon asset check & ITSAppUsesNonExemptEncryption in Info.plist
  5. Screenshots_AppStore PNG dimensions & alpha-channel absence (with optional --fix-alpha)
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import subprocess
import sys
from dataclasses import dataclass, asdict


def resolve_root(repo_arg: str | None) -> pathlib.Path:
    if repo_arg:
        return pathlib.Path(repo_arg).expanduser().resolve()
    cwd = pathlib.Path.cwd()
    if (cwd / "APP_STORE.md").exists() or (cwd / "project.yml").exists():
        return cwd
    return pathlib.Path(__file__).resolve().parent.parent


ROOT = pathlib.Path(__file__).resolve().parent.parent
EXCLUDED_DIRS = {".xcodeproj", "build", "DerivedData", ".build", ".git", "Pods"}

LIMITS = {
    "App Name": 30,
    "Subtitle": 30,
    "Promotional Text": 170,
    "Keywords": 100,
    "Description": 4000,
    "What's New": 4000,
}

# Guideline 2.3.7: Pricing references are rejected in metadata fields outside Description
PRICING_PATTERNS = [
    r"(?<!-)\bfree\b",
    r"\b100%\s*free\b",
    r"\bno\s+paywall(s)?\b",
    r"\bzero\s+paywall(s)?\b",
    r"\bno\s+subscription(s)?\b",
    r"\bno\s+in-?app\s+purchase(s)?\b",
    r"\$\s*0(\.00)?\b",
    r"\bfree\s+download\b",
]

# Standard App Store screenshot & promotional banner pixel sizes (width, height)
VALID_IMAGE_SIZES = {
    (1320, 2868): "6.9-inch iPhone (portrait)",
    (2868, 1320): "6.9-inch iPhone (landscape)",
    (1290, 2796): "6.7-inch iPhone (portrait)",
    (2796, 1290): "6.7-inch iPhone (landscape)",
    (1284, 2778): "6.5-inch iPhone (portrait)",
    (2778, 1284): "6.5-inch iPhone (landscape)",
    (1260, 2736): "6.5-inch iPhone alt (portrait)",
    (1242, 2688): "6.5-inch iPhone legacy (portrait)",
    (1206, 2622): "6.3-inch iPhone (portrait)",
    (1179, 2556): "6.1-inch iPhone (portrait)",
    (2064, 2752): "13-inch iPad (portrait)",
    (2048, 2732): "12.9-inch iPad (portrait)",
    (5244, 2950): "App Store Universal Header (16:9)",
    (3840, 1646): "App Store Product Page Banner (21:9)",
    (3840, 2560): "App Store Search Banner (3:2)",
}


@dataclass
class Finding:
    level: str  # "PASS" | "WARN" | "ERROR"
    category: str
    message: str


def is_excluded(path: pathlib.Path) -> bool:
    return any(part in EXCLUDED_DIRS or part.endswith(".xcodeproj") for part in path.parts)


def extract_fenced_section(markdown: str, heading: str) -> str | None:
    normalized = markdown.replace("\r\n", "\n")
    start_m = re.search(rf"^###\s+{re.escape(heading)}\b[^\n]*\n", normalized, flags=re.M)
    if not start_m:
        return None
    rest = normalized[start_m.end() :]
    next_h = re.search(r"^#{1,3}\s+", rest, flags=re.M)
    block = rest[: next_h.start()] if next_h else rest
    fence_m = re.search(r"```(?:text)?\n(.*?)```", block, flags=re.S)
    if not fence_m:
        return None
    return fence_m.group(1).strip()


def extract_table_field(markdown: str, field_name: str) -> str | None:
    normalized = markdown.replace("\r\n", "\n")
    pattern_bt = rf"\|\s*\*\*{re.escape(field_name)}\*\*[^|]*\|\s*`([^`]+)`"
    match = re.search(pattern_bt, normalized)
    if match:
        return match.group(1).strip()
    pattern_plain = rf"\|\s*\*\*{re.escape(field_name)}\*\*[^|]*\|\s*([^|\n]+)"
    match = re.search(pattern_plain, normalized)
    if match:
        val = re.sub(r"\s*\*.*?\*\s*$", "", match.group(1)).strip()
        return val or None
    return None


def check_pricing_terms(field_name: str, value: str, findings: list[Finding]) -> None:
    for pat in PRICING_PATTERNS:
        m = re.search(pat, value, flags=re.IGNORECASE)
        if m:
            findings.append(
                Finding(
                    "ERROR",
                    "Guideline 2.3.7",
                    f"{field_name} contains pricing term '{m.group(0)}'. Remove pricing language from {field_name}.",
                )
            )
            return


def check_app_store_md(findings: list[Finding]) -> None:
    md_path = ROOT / "APP_STORE.md"
    if not md_path.exists():
        findings.append(Finding("ERROR", "Metadata", "APP_STORE.md not found in repo root."))
        return

    md = md_path.read_text(encoding="utf-8")

    # App Name from reference table
    app_name = extract_table_field(md, "App Name")
    if app_name:
        if len(app_name) > LIMITS["App Name"]:
            findings.append(Finding("ERROR", "Metadata", f"App Name is {len(app_name)}/{LIMITS['App Name']} chars: '{app_name}'"))
        else:
            findings.append(Finding("PASS", "Metadata", f"App Name: {len(app_name)}/{LIMITS['App Name']} chars"))
        check_pricing_terms("App Name", app_name, findings)

    sections = ["Subtitle", "Promotional Text", "Keywords", "Description", "What's New"]
    pricing_checked = {"Subtitle", "Promotional Text", "Keywords", "What's New"}

    for name in sections:
        val = extract_fenced_section(md, name)
        if val is None:
            findings.append(Finding("WARN", "Metadata", f"Section '### {name}' with fenced ```text block not found in APP_STORE.md."))
            continue

        limit = LIMITS[name]
        if len(val) > limit:
            findings.append(Finding("ERROR", "Metadata", f"{name} exceeds limit: {len(val)}/{limit} chars."))
        else:
            findings.append(Finding("PASS", "Metadata", f"{name}: {len(val)}/{limit} chars"))

        if name in pricing_checked:
            check_pricing_terms(name, val, findings)

        if name == "Keywords":
            if ", " in val:
                findings.append(Finding("WARN", "ASO", "Keywords contain spaces after commas — remove spaces to save characters."))
            terms = [t.strip().lower() for t in val.split(",") if t.strip()]
            dupes = sorted({t for t in terms if terms.count(t) > 1})
            if dupes:
                findings.append(Finding("WARN", "ASO", f"Duplicate keywords found: {', '.join(dupes)}"))


def check_project_yml(findings: list[Finding]) -> None:
    yml_path = ROOT / "project.yml"
    if not yml_path.exists():
        findings.append(Finding("WARN", "XcodeGen", "project.yml not found (skipping XcodeGen checks)."))
        return

    raw_text = yml_path.read_text(encoding="utf-8")
    text = "\n".join(line.split("#", 1)[0] for line in raw_text.splitlines())
    versions = re.findall(r"""MARKETING_VERSION:\s*['"]?([0-9]+\.[0-9]+(?:\.[0-9]+)?)['"]?""", text)
    unique_versions = sorted(set(versions))
    if not versions:
        findings.append(Finding("WARN", "XcodeGen", "No MARKETING_VERSION found in project.yml."))
    elif len(unique_versions) > 1:
        findings.append(
            Finding(
                "ERROR",
                "XcodeGen",
                f"Mismatched MARKETING_VERSION across targets in project.yml: {', '.join(unique_versions)}",
            )
        )
    else:
        findings.append(Finding("PASS", "XcodeGen", f"MARKETING_VERSION synced across targets: {unique_versions[0]}"))

    team_matches = re.findall(r"""DEVELOPMENT_TEAM:\s*['"]?([A-Za-z0-9_]*)['"]?""", text)
    valid_teams = [t for t in team_matches if re.fullmatch(r"[A-Z0-9]{10}", t)]
    if not valid_teams or "YOUR_TEAM_ID" in text:
        findings.append(
            Finding(
                "WARN",
                "Signing",
                "DEVELOPMENT_TEAM is unset or invalid in project.yml. Set your 10-char Apple Team ID before archiving for App Store Connect.",
            )
        )
    else:
        findings.append(Finding("PASS", "Signing", "DEVELOPMENT_TEAM is configured in project.yml"))


def check_privacy_and_plist(findings: list[Finding]) -> None:
    privacy_files = [p for p in ROOT.rglob("PrivacyInfo.xcprivacy") if not is_excluded(p)]
    if not privacy_files:
        findings.append(Finding("ERROR", "Privacy", "No PrivacyInfo.xcprivacy found (ITMS-91053 requires a privacy manifest)."))
    else:
        findings.append(Finding("PASS", "Privacy", f"Found {len(privacy_files)} PrivacyInfo.xcprivacy manifest(s)"))

    plist_files = [p for p in ROOT.rglob("Info.plist") if not is_excluded(p)]
    if not plist_files:
        findings.append(Finding("WARN", "Export Compliance", "No Info.plist found to verify ITSAppUsesNonExemptEncryption."))
    else:
        has_export_key = any("ITSAppUsesNonExemptEncryption" in p.read_text(encoding="utf-8", errors="ignore") for p in plist_files)
        if has_export_key:
            findings.append(Finding("PASS", "Export Compliance", "ITSAppUsesNonExemptEncryption is declared in Info.plist"))
        else:
            findings.append(
                Finding(
                    "WARN",
                    "Export Compliance",
                    "ITSAppUsesNonExemptEncryption missing from Info.plist (App Store Connect will prompt on every build).",
                )
            )

    # AppIcon 1024x1024 asset check
    icon_sets = [p for p in ROOT.rglob("AppIcon.appiconset") if p.is_dir() and not is_excluded(p)]
    if icon_sets:
        has_icon_png = any(list(icon_dir.glob("*.png")) for icon_dir in icon_sets)
        if has_icon_png:
            findings.append(Finding("PASS", "App Icon", "AppIcon.appiconset contains a PNG asset"))
        else:
            findings.append(
                Finding(
                    "WARN",
                    "App Icon",
                    "AppIcon.appiconset has no 1024x1024 PNG yet (App Store Connect requires an app icon before archiving).",
                )
            )


def inspect_png_sips(path: pathlib.Path) -> tuple[int, int, bool]:
    out = subprocess.check_output(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", "-g", "hasAlpha", str(path)],
        text=True,
        stderr=subprocess.DEVNULL,
    )
    width = int(re.search(r"pixelWidth:\s*(\d+)", out).group(1))
    height = int(re.search(r"pixelHeight:\s*(\d+)", out).group(1))
    has_alpha = re.search(r"hasAlpha:\s*(yes|no)", out, re.IGNORECASE).group(1).lower() == "yes"
    return width, height, has_alpha


def strip_alpha_png(path: pathlib.Path) -> None:
    tmp_bmp = path.with_suffix(".tmp.bmp")
    try:
        subprocess.check_call(["sips", "-s", "format", "bmp", str(path), "--out", str(tmp_bmp)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.check_call(["sips", "-s", "format", "png", str(tmp_bmp), "--out", str(path)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        if tmp_bmp.exists():
            tmp_bmp.unlink()


def check_screenshots(findings: list[Finding], fix_alpha: bool) -> None:
    shot_dir = ROOT / "Screenshots_AppStore"
    if not shot_dir.exists():
        findings.append(Finding("WARN", "Screenshots", "Screenshots_AppStore/ directory not found (skipping asset checks)."))
        return

    pngs = sorted(p for p in shot_dir.glob("*.png"))
    if not pngs:
        findings.append(Finding("WARN", "Screenshots", "No top-level PNGs in Screenshots_AppStore/ yet (run make screenshots)."))
        return

    bad_alpha = 0
    bad_size = 0
    inspect_failed = 0
    for png in pngs:
        try:
            w, h, has_alpha = inspect_png_sips(png)
            if has_alpha:
                if fix_alpha:
                    strip_alpha_png(png)
                    _, _, still_alpha = inspect_png_sips(png)
                    if not still_alpha:
                        findings.append(Finding("PASS", "Screenshots", f"Stripped alpha channel from {png.name} ({w}x{h})"))
                    else:
                        bad_alpha += 1
                        findings.append(Finding("ERROR", "Screenshots", f"{png.name} still has alpha channel after --fix-alpha."))
                else:
                    bad_alpha += 1
                    findings.append(
                        Finding(
                            "ERROR",
                            "Screenshots",
                            f"{png.name} ({w}x{h}) has an alpha channel — App Store Connect requires RGB PNGs. Run with --fix-alpha.",
                        )
                    )
        except Exception as exc:
            inspect_failed += 1
            findings.append(Finding("WARN", "Screenshots", f"Could not inspect/process {png.name}: {exc}"))
            continue

        if (w, h) not in VALID_IMAGE_SIZES:
            bad_size += 1
            findings.append(
                Finding(
                    "WARN",
                    "Screenshots",
                    f"{png.name} has non-standard App Store size {w}x{h}.",
                )
            )

    if bad_alpha == 0 and bad_size == 0 and inspect_failed == 0:
        findings.append(Finding("PASS", "Screenshots", f"All {len(pngs)} PNG(s) in Screenshots_AppStore/ are valid RGB App Store dimensions"))


def main() -> int:
    global ROOT
    parser = argparse.ArgumentParser(description="App Store Preflight Validator")
    parser.add_argument("--repo", help="Path to target iOS repo (defaults to CWD if APP_STORE.md exists, else kit root)")
    parser.add_argument("--json", action="store_true", help="Output structured JSON for AI agents/CI")
    parser.add_argument("--fix-alpha", action="store_true", help="Automatically strip alpha channels from PNGs in Screenshots_AppStore/")
    parser.add_argument("--strict", action="store_true", help="Treat warnings as errors")
    args = parser.parse_args()
    ROOT = resolve_root(args.repo)

    findings: list[Finding] = []
    check_app_store_md(findings)
    check_project_yml(findings)
    check_privacy_and_plist(findings)
    check_screenshots(findings, fix_alpha=args.fix_alpha)

    errors = [f for f in findings if f.level == "ERROR"]
    warns = [f for f in findings if f.level == "WARN"]

    if args.json:
        print(json.dumps({"errors": len(errors), "warnings": len(warns), "findings": [asdict(f) for f in findings]}, indent=2))
    else:
        colors = {"PASS": "\033[32m", "WARN": "\033[33m", "ERROR": "\033[31m"}
        reset = "\033[0m"
        print("=== App Store Preflight Check ===")
        for f in findings:
            c = colors.get(f.level, "")
            print(f"{c}[{f.level:<5}]{reset} ({f.category}) {f.message}")
        print(f"\nSummary: {len(errors)} error(s), {len(warns)} warning(s)")

    if errors or (args.strict and warns):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
