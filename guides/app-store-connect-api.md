# App Store Connect API Setup Guide

[`scripts/asc_sync.py`](../scripts/asc_sync.py) talks directly to Apple's **App Store Connect API v1** using zero third-party dependencies (just stock macOS `python3` + `openssl`).

It lets you and your AI agent:
- Check App Store version states and Xcode Cloud build processing status (`--status`)
- Sync `Subtitle`, `Promotional Text`, `Keywords`, `Description`, `What's New`, and URLs directly from [`APP_STORE.md`](../APP_STORE.md) (`--sync-metadata`)
- Upload RGB PNG screenshots from `Screenshots_AppStore/` (`--upload-screenshots`)

---

## 1. Create an App Store Connect API Key

1. Open [App Store Connect](https://appstoreconnect.apple.com) → **Users and Access** → **Integrations** → **App Store Connect API**.
2. Under **Team Keys**, click **Generate API Key** (or **+**).
3. Name: e.g. `iOS Ship Kit CLI`.
4. Access: **App Manager** (minimum role needed to edit metadata and upload screenshots).
5. Click **Generate**, then:
   - **Download the `.p8` private key** (Apple only lets you download it once — store it outside your repo, e.g., `~/.appstoreconnect/AuthKey_<KEY_ID>.p8`, with `chmod 600`).
   - Copy the **Issuer ID** (UUID at top of the page).
   - Copy the **Key ID** (10-character ID next to your key).

---

## 2. Configure `.env.asc` (Gitignored)

```bash
cp .env.asc.example .env.asc
```

Edit `.env.asc`:

```env
ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000
ASC_KEY_ID=ABC1234567
ASC_KEY_PATH=/Users/yourname/.appstoreconnect/AuthKey_ABC1234567.p8
ASC_BUNDLE_ID=com.yourname.yourapp
ASC_LOCALE=en-US
```

> **Security:** `.env.asc` and `*.p8` are already in `.gitignore`. Never commit API keys to Git.

---

## 3. Verify & Run

```bash
# 1. Verify JWT signing and API authentication
python3 scripts/asc_sync.py --check-auth

# 2. Check current App Store versions & Xcode Cloud build processing status
python3 scripts/asc_sync.py --status

# 3. Preview metadata payload from APP_STORE.md without writing
python3 scripts/asc_sync.py --dry-run

# 4. Push metadata updates to your editable App Store version
python3 scripts/asc_sync.py --sync-metadata

# 5. Upload 6.9", 6.7", and 6.3" screenshots from Screenshots_AppStore/
python3 scripts/asc_sync.py --upload-screenshots
```

---

## How Zero-Dependency ES256 Signing Works

Apple requires JWTs signed with **ES256** (ECDSA P-256 + SHA-256) in raw IEEE P1363 format (`r || s`, 64 bytes). `scripts/asc_sync.py` signs the JWT header/payload via macOS's built-in `openssl dgst -sha256 -sign`, converts the ASN.1 DER signature to raw `r || s` in pure Python, and sends requests with `urllib.request`.
