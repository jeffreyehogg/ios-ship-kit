# iOS Ship Kit

**Go from SwiftUI app to the Apple App Store without fighting Xcode, Fastlane, or surprise rejections.**

Built for solo developers and AI coding agents (Claude Code, Cursor, Codex, Antigravity). Everything runs on built-in macOS tools — **no Ruby, no Node, no `pip install`**.

<p align="center">
  <img src="Screenshots_AppStore/6.9_inch_1_Home.png" alt="Auto-generated App Store Screenshot 1" width="230" />
  &nbsp;&nbsp;
  <img src="Screenshots_AppStore/6.9_inch_2_Interactive.png" alt="Auto-generated App Store Screenshot 2" width="230" />
</p>

---

## Why This Exists

Shipping an iOS app usually breaks in the same 5 places:
1. AI agents break `.xcodeproj` files → **Solved with `project.yml` (XcodeGen).**
2. Copy-pasting release notes and losing track of character limits → **Solved with `APP_STORE.md`.**
3. Surprise App Review rejections (pricing words in Subtitle, missing privacy manifest, transparent PNGs) → **Solved with `make preflight`.**
4. Spending hours making App Store screenshots → **Solved with `make screenshots` (clean `9:41` status bar + framed `6.9"`, `6.7"`, `6.3"` PNGs).**
5. Messy code-signing & manual uploads → **Solved with Xcode Cloud (`git push origin main`).**

---

## Choose Your Path

### Path A — Starting a New iOS App (5 Minutes)

**Requirements:** A Mac with Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

1. Click **Use this template** on GitHub (or clone):
   ```bash
   git clone https://github.com/jeffreyehogg/ios-ship-kit.git my-app
   cd my-app
   ```
2. **Name your app** (sets App Name, Bundle ID, and Team ID everywhere):
   ```bash
   ./scripts/init.sh
   ```
3. **Build, test, and run preflight checks:**
   ```bash
   make build
   make test
   make preflight
   ```
4. **Generate App Store screenshots** (edit headlines & colors in [`Screenshots_AppStore/slides.json`](Screenshots_AppStore/slides.json)):
   ```bash
   make screenshots
   ```
5. **Turn on automatic uploads** with [Xcode Cloud](guides/xcode-cloud-setup.md) (5-minute one-time setup). From then on, `git push origin main` archives and uploads your build to App Store Connect automatically.
6. **Submit in App Store Connect:** Paste your copy from [`APP_STORE.md`](APP_STORE.md), attach the Xcode Cloud build, and click Submit.

---

### Path B — Already Have an iOS App?

You don't need to start over:

1. Clone this repo once locally (`git clone https://github.com/jeffreyehogg/ios-ship-kit.git`).
2. Copy [`APP_STORE.md`](APP_STORE.md) into your existing app repo and fill in your **Bundle ID** and metadata (and optionally copy [`skill/SKILL.md`](skill/SKILL.md) for your AI agent).
3. Run the tools from `ios-ship-kit` against your app:

```bash
# Check your existing app for App Review traps & PNG alpha issues
python3 scripts/preflight.py --repo /path/to/your-app

# Optional: check live App Store & Xcode Cloud build status
python3 scripts/asc_sync.py --repo /path/to/your-app --status
```

---

## Optional Power-Up: App Store Connect API

You **do not** need an API key to use this kit. If you want to skip copy-pasting metadata/screenshots and check build status from the terminal, run the 1-minute setup wizard once (works across all your iOS apps):

```bash
make asc-setup     # Guided setup — auto-detects your downloaded .p8 key
make status        # Check App Store review state & Xcode Cloud builds
make sync          # Push copy from APP_STORE.md to App Store Connect
```

See [`guides/app-store-connect-api.md`](guides/app-store-connect-api.md) for details.

---

## All Commands

Run `make help` anytime:

| Command | What It Does |
| :--- | :--- |
| `./scripts/init.sh` | Rename the starter app, Bundle ID, and Team ID |
| `make generate` | Regenerate `.xcodeproj` from `project.yml` |
| `make build` | Build the app for iOS Simulator |
| `make test` | Run Swift unit tests on an available iPhone Simulator |
| `make preflight` | Catch metadata limits, Guidelines 2.3.7 / 2.3.10 / 5.1.1 / 2.5.1 / 3.1.2, version mismatches, privacy manifests & PNG alpha channels (add `--check-urls` to test live URLs) |
| `make screenshots` | Capture clean `9:41` Simulator screenshots and frame `6.9"`, `6.7"`, `6.3"` RGB PNGs |
| `make frame` | Re-frame raw screenshots in `Screenshots_AppStore/raw/` after tweaking `slides.json` (run `make screenshots` once first) |
| `make asc-setup` | *(Optional)* One-time wizard to connect App Store Connect API |
| `make status` | *(Optional)* Check live App Store version & Xcode Cloud build status |
| `make dry-run` | *(Optional)* Preview App Store Connect metadata payload without writing |
| `make sync` | *(Optional)* Push `APP_STORE.md` copy to App Store Connect (run `make dry-run` first) |

---

## Guides & Checklists

- **[Xcode Cloud Setup](guides/xcode-cloud-setup.md)** — Auto-build and upload on `git push origin main`
- **[App Review Playbook](guides/app-review-playbook.md)** — Common rejection reasons (2.1, 2.3.7, 1.4.1, ITMS-91053) and how to avoid them
- **[App Store Connect API](guides/app-store-connect-api.md)** — *(Optional)* Automate metadata and screenshot uploads
- **Feature Presets:** [In-App Purchases & Subscriptions](guides/presets/storekit-subscriptions.md) · [User Accounts & Login](guides/presets/auth-accounts.md) · [Widgets, watchOS & CarPlay](guides/presets/extensions.md)
- **Ready-to-Host Pages:** [`docs/privacy.html`](docs/privacy.html) · [`docs/support.html`](docs/support.html) *(replace `support@example.com` and host via GitHub Pages or your site for required App Store Connect URLs)*

---

## Shipped With This Workflow

Extracted from real App Store launches built with SwiftUI and AI coding agents:
- **Aura** — Audiobooks & Podcasts (iOS, Watch, Widgets, CarPlay)
- **Tend** — Baby Tracker & First Foods (iOS, Live Activities, Widgets)
- **AlgoQuest** — Offline Swift & Python Coding Puzzles (iOS, SpriteKit)

---

## License

MIT — see [`LICENSE`](LICENSE). Contributions welcome (see [`CONTRIBUTING.md`](CONTRIBUTING.md)).
