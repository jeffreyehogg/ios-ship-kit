# App Store Connect API Setup Guide *(Optional)*

> **Completely Optional:** You do **not** need an App Store Connect API key to use `ios-ship-kit`. The default workflow (XcodeGen + `APP_STORE.md` + `make preflight` + `make screenshots` + Xcode Cloud) works with zero secrets. Set this up only if you want terminal commands to check build status or push metadata/screenshots automatically.

[`scripts/asc_sync.py`](../scripts/asc_sync.py) talks directly to Apple's **App Store Connect API v1** using zero third-party dependencies (stock macOS `python3` + `openssl`).

---

## Quickest Setup (Recommended — 1 Command)

1. Go to **[App Store Connect → Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)** → **Team Keys** → **+** → Name: `iOS Ship Kit`, Access: **App Manager** → **Generate**.
2. Click **Download** to save `AuthKey_<KEY_ID>.p8` to `~/Downloads`, and copy the **Issuer ID** at the top of the page.
3. Run the interactive setup wizard:
   ```bash
   make asc-setup
   # (or: python3 scripts/asc_sync.py --setup)
   ```
   It finds your `.p8` file in `~/Downloads`, extracts the Key ID from the filename, secures it in `~/.appstoreconnect/` (`chmod 600`), and saves `~/.appstoreconnect/.env.asc` once for all your iOS repos.

---

## Verify & Run

```bash
# 1. Verify JWT signing and API authentication
python3 scripts/asc_sync.py --check-auth

# 2. Check current App Store versions & Xcode Cloud build processing status
make status
# (or against another repo: python3 scripts/asc_sync.py --repo /path/to/app --status)

# 3. Preview metadata payload from APP_STORE.md without writing
make dry-run

# 4. Push metadata updates to your editable App Store version
make sync

# 5. Upload screenshots from Screenshots_AppStore/
#    Uploads 6.9" (or 6.7" if no 6.9") -> APP_IPHONE_67, 6.5" -> APP_IPHONE_65, 6.3" -> APP_IPHONE_61.
#    Add --replace-screenshots to clear existing screenshots in each set first.
python3 scripts/asc_sync.py --upload-screenshots
python3 scripts/asc_sync.py --upload-screenshots --replace-screenshots
```

---

## Manual Setup (Alternative)

### Step 1: Generate an API Key
1. Open [App Store Connect](https://appstoreconnect.apple.com) → **Users and Access** → **Integrations** → **App Store Connect API** → **Team Keys**.
2. Click **Generate API Key** (**App Manager** role), download `AuthKey_<KEY_ID>.p8`, and move it to `~/.appstoreconnect/` (`chmod 600`).

### Step 2: Configure `.env.asc` (Per-Repo or Global)
To **configure once across all your iOS apps**, place `.env.asc` at `~/.appstoreconnect/.env.asc` and leave `ASC_BUNDLE_ID` blank (each app's Bundle ID is read automatically from its `APP_STORE.md`):

```bash
mkdir -p ~/.appstoreconnect && chmod 700 ~/.appstoreconnect
cp .env.asc.example ~/.appstoreconnect/.env.asc
chmod 600 ~/.appstoreconnect/.env.asc
```

```env
ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000
ASC_KEY_ID=ABC1234567
ASC_KEY_PATH=/Users/yourname/.appstoreconnect/AuthKey_ABC1234567.p8
ASC_BUNDLE_ID=
ASC_LOCALE=en-US
```

> **Lookup order:** `asc_sync.py` checks `<target-repo>/.env.asc` → `~/.appstoreconnect/.env.asc` → `<ios-ship-kit>/.env.asc`. `.env.asc` and `*.p8` are gitignored — never commit API keys to Git.

---

## How Zero-Dependency ES256 Signing Works

Apple requires JWTs signed with **ES256** (ECDSA P-256 + SHA-256) in raw IEEE P1363 format (`r || s`, 64 bytes). `scripts/asc_sync.py` signs the JWT header/payload via macOS's built-in `openssl dgst -sha256 -sign`, converts the ASN.1 DER signature to raw `r || s` in pure Python, and sends requests with `urllib.request`.
