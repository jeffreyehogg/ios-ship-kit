# App Store Connect API Setup Guide *(Optional)*

> **Completely Optional:** You do **not** need an App Store Connect API key to use `ios-ship-kit`. The default workflow (XcodeGen + `APP_STORE.md` + `preflight.py` + `screenshots.sh` + Xcode Cloud) works with zero secrets. Set this up only if you want terminal commands to check build status or push metadata/screenshots automatically.

[`scripts/asc_sync.py`](../scripts/asc_sync.py) talks directly to Apple's **App Store Connect API v1** using zero third-party dependencies (stock macOS `python3` + `openssl`).

---

## Quickest Setup (1 Command)

1. Go to **[App Store Connect → Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)** → **Team Keys** → **+** → Name: `iOS Ship Kit`, Access: **App Manager** → **Generate**.
2. Click **Download** to save `AuthKey_<KEY_ID>.p8` to `~/Downloads`, and copy the **Issuer ID** at the top of the page.
3. Run the interactive setup wizard:
   ```bash
   python3 scripts/asc_sync.py --setup
   ```
   It automatically finds your `.p8` file in `~/Downloads`, extracts the Key ID from the filename, secures it in `~/.appstoreconnect/` (`chmod 600`), and saves `~/.appstoreconnect/.env.asc` once for all your iOS repos.

---

## Manual Setup (Alternative)

1. Open [App Store Connect](https://appstoreconnect.apple.com) → **Users and Access** → **Integrations** → **App Store Connect API**.
2. Under **Team Keys**, click **Generate API Key** (or **+**).
3. Name: e.g. `iOS Ship Kit CLI`.
4. Access: **App Manager** (minimum role needed to edit metadata and upload screenshots).
5. Click **Generate**, then:
   - **Download the `.p8` private key** (Apple only lets you download it once — store it outside your repo, e.g., `~/.appstoreconnect/AuthKey_<KEY_ID>.p8`, with `chmod 600`).
   - Copy the **Issuer ID** (UUID at top of the page).
   - Copy the **Key ID** (10-character ID next to your key).

---

## 2. Configure `.env.asc` (Per-Repo or Global)

For a **single repo**, copy `.env.asc.example` to `.env.asc` in your repo root.  
To **configure once across all your iOS apps**, place it at `~/.appstoreconnect/.env.asc` and leave `ASC_BUNDLE_ID` blank (each app's Bundle ID is read automatically from its `APP_STORE.md`):

```bash
mkdir -p ~/.appstoreconnect && chmod 700 ~/.appstoreconnect
cp .env.asc.example ~/.appstoreconnect/.env.asc
chmod 600 ~/.appstoreconnect/.env.asc
```

Edit `~/.appstoreconnect/.env.asc`:

```env
ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000
ASC_KEY_ID=ABC1234567
ASC_KEY_PATH=/Users/yourname/.appstoreconnect/AuthKey_ABC1234567.p8
# Leave ASC_BUNDLE_ID blank to auto-detect from each repo's APP_STORE.md
ASC_BUNDLE_ID=
ASC_LOCALE=en-US
```

> **Lookup order:** `asc_sync.py` checks `<repo>/.env.asc` → `~/.appstoreconnect/.env.asc` → `<ios-ship-kit>/.env.asc`. `.env.asc` and `*.p8` are gitignored — never commit API keys to Git.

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
