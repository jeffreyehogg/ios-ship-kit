# iOS Ship Kit

An **AI-agent-native template, toolkit, and walkthrough** for building and shipping iOS apps to the Apple App Store with **XcodeGen**, **Xcode Cloud**, **`APP_STORE.md`**, **zero-dependency App Store Connect API sync**, and **automated screenshot framing**.

Battle-tested across real App Store launches and rejections—designed so you (and your AI coding agent) can go from idea to App Store review without fighting `.xcodeproj` merge conflicts, Fastlane Ruby versions, or surprise rejections.

---

## What's Inside

| Component | Purpose |
| :--- | :--- |
| **[`project.yml`](project.yml)** | Declarative **XcodeGen** spec (Swift 6, strict concurrency, unit + UI tests, optional Widget/Watch templates) so AI agents never corrupt `.xcodeproj`. |
| **[`AGENTS.md`](AGENTS.md)** | Operating manual that teaches Claude Code, Cursor, Codex, and Antigravity how to build, test, bump versions, and ship safely. |
| **[`APP_STORE.md`](APP_STORE.md)** | Single source of truth for App Store copy, character limits, App Review notes, release history, and ASO analytics. |
| **[`scripts/init.sh`](scripts/init.sh)** | Interactive 10-second bootstrapper to rename the starter app, Bundle ID, and Team ID across the repo. |
| **[`scripts/preflight.py`](scripts/preflight.py)** | Zero-dependency linter: checks character limits, **Guideline 2.3.7** pricing traps, multi-target version sync, `PrivacyInfo.xcprivacy`, export compliance, and RGB PNG alpha channels. |
| **[`scripts/asc_sync.py`](scripts/asc_sync.py)** | Zero-dependency **App Store Connect API** client (Python 3 + macOS `openssl`): checks build status, syncs metadata from `APP_STORE.md`, and uploads screenshots. |
| **[`scripts/screenshots.sh`](scripts/screenshots.sh)** & **[`scripts/frame_screenshots.swift`](scripts/frame_screenshots.swift)** | Captures clean `9:41` Simulator screenshots via XCUITest and composites marketing slides (`6.9"`, `6.7"`, `6.3"` alpha-free RGB PNGs) using native macOS CoreGraphics. |
| **[`guides/`](guides/)** | Step-by-step guides for [Xcode Cloud](guides/xcode-cloud-setup.md), [App Store Connect API](guides/app-store-connect-api.md), [App Review Playbook](guides/app-review-playbook.md), and modular presets ([StoreKit 2](guides/presets/storekit-subscriptions.md), [Auth & Accounts](guides/presets/auth-accounts.md), [Widgets & Watch](guides/presets/extensions.md)). |
| **[`docs/`](docs/)** | Ready-to-host [`privacy.html`](docs/privacy.html) and [`support.html`](docs/support.html) pages for GitHub Pages, Vercel, or Cloudflare Pages. |
| **[`skill/SKILL.md`](skill/SKILL.md)** | Drop-in **AI Agent Skill** you can copy into any *existing* iOS repository. |

---

## Quick Start (New App)

### Prerequisites
- macOS with Xcode 16+ installed
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- Apple Developer Program membership (for Xcode Cloud & App Store Connect)

### 1. Clone or Use This Template
```bash
git clone https://github.com/jeffreyehogg/ios-ship-kit.git my-app
cd my-app
```

### 2. Initialize Your App Identity
```bash
./scripts/init.sh
```
This renames `ShipKitApp`, updates `project.yml`, `AGENTS.md`, `APP_STORE.md`, `Info.plist`, and regenerates your `.xcodeproj`.

### 3. Build, Test & Run Preflight
```bash
xcodegen generate
xcodebuild -project MyApp.xcodeproj -scheme MyApp -destination 'generic/platform=iOS Simulator' build
python3 scripts/preflight.py
```

### 4. Generate App Store Screenshots
Edit `Screenshots_AppStore/slides.json` with your headlines and brand colors, then run:
```bash
./scripts/screenshots.sh
```
Outputs ready-to-upload RGB PNGs (`1320×2868`, `1290×2796`, `1206×2622`) with clean `9:41` status bars and zero alpha channels:

<p align="center">
  <img src="Screenshots_AppStore/6.9_inch_1_Home.png" alt="Generated App Store Screenshot 1" width="240" />
  &nbsp;&nbsp;
  <img src="Screenshots_AppStore/6.9_inch_2_Interactive.png" alt="Generated App Store Screenshot 2" width="240" />
</p>

### 5. Wire Up Xcode Cloud (5 Minutes)
Follow **[`guides/xcode-cloud-setup.md`](guides/xcode-cloud-setup.md)** once. After that, every `git push origin main` automatically archives, increments your build number, and uploads to App Store Connect.

### 6. Submit to App Store Connect
- **Default (Zero API Keys Required):** Paste copy from `APP_STORE.md` into App Store Connect, attach the Xcode Cloud build, and submit. You **do not** need an App Store Connect API key to use `ios-ship-kit`.
- **Optional Power-Up (Automate Metadata & Screenshots):** Run the one-time interactive wizard (auto-detects your downloaded `.p8` key and configures `~/.appstoreconnect/.env.asc` once for all your apps):
  ```bash
  python3 scripts/asc_sync.py --setup
  python3 scripts/asc_sync.py --status
  python3 scripts/asc_sync.py --sync-metadata
  python3 scripts/asc_sync.py --upload-screenshots
  ```

---

## Using with an Existing iOS App

You don't need to start from scratch. Copy these files into your existing repo:
1. `APP_STORE.md` (fill in your app details)
2. `scripts/preflight.py` and `scripts/asc_sync.py`
3. `skill/SKILL.md` (into your agent's skills directory) or merge the release section of `AGENTS.md` into your own `AGENTS.md`

---

## Why Zero Dependencies?

Everything in `scripts/` runs on stock macOS tools (`python3`, `openssl`, `sips`, `swift`, `xcrun`). No `Gemfile`, no Ruby version managers, no `node_modules`, no `pip install` — so both humans and AI agents can run every command immediately.

---

## License

MIT — see [`LICENSE`](LICENSE).
