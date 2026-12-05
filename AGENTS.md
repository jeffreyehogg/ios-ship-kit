# AGENTS.md — Developer & AI Agent Operating Manual

This document defines the build, test, and App Store release contract for AI coding agents and developers working in this iOS repository.

---

## 1. Project Architecture & Targets

- **Project Generator:** **XcodeGen** ([`project.yml`](project.yml)). **Never hand-edit `.xcodeproj/project.pbxproj`.** Always edit `project.yml` and run `xcodegen generate`.
- **Language & Concurrency:** Swift 6.0 with `SWIFT_STRICT_CONCURRENCY: complete`.
- **Targets:**
  - `ShipKitApp` (`com.example.shipkit`): Main iOS 17.0+ SwiftUI app.
  - `ShipKitAppTests`: Swift Testing unit & integration tests.
  - `ShipKitAppUITests`: XCUITest smoke & App Store screenshot capture tests.

---

## 2. Build, Test & Verification Commands

Run these commands after code or configuration changes:

```bash
# 1. Regenerate Xcode project (required after adding/removing files or editing project.yml)
xcodegen generate

# 2. Build for iOS Simulator
xcodebuild -project ShipKitApp.xcodeproj -scheme ShipKitApp \
  -destination 'generic/platform=iOS Simulator' build

# 3. Run unit tests (adjust simulator name to an installed iOS simulator if needed)
xcodebuild -project ShipKitApp.xcodeproj -scheme ShipKitApp \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -only-testing:ShipKitAppTests test

# 4. Run App Store preflight checks (metadata limits, Guideline 2.3.7, version sync, RGB PNGs)
python3 scripts/preflight.py
```

---

## 3. App Store Release Contract (For AI Agents)

Whenever preparing a release, version bump, or App Store submission:

1. **Read [`APP_STORE.md`](APP_STORE.md) first** — it is the single source of truth for App Store copy, metadata limits, App Review notes, release history, and analytics.
2. **Enforce App Review guardrails automatically:**
   - **Guideline 2.3.7:** Never include pricing terms (`Free`, `100% Free`, `No Paywall`, `No Subscriptions`, `$0`) in the **Subtitle**, **Promotional Text**, **Keywords**, **What's New**, **Screenshots**, or **Banners**.
   - **ITMS-91053:** Keep `PrivacyInfo.xcprivacy` present in every app and extension target.
   - **Multi-target versions:** Keep `MARKETING_VERSION` identical across the main app and any extensions (Widgets, Watch, etc.) in `project.yml`.
3. **Update `APP_STORE.md`:**
   - Draft concise `What's New` release notes and update `Promotional Text` / `Description` / `Keywords` if user-facing features changed.
   - Append the new version entry under **Release History & Changelog**.
4. **Verify before pushing:**
   - Run `xcodegen generate`, Simulator build, `ShipKitAppTests`, and `python3 scripts/preflight.py`.
5. **Ship via Xcode Cloud:**
   - Commit and push to `origin/main` so **Xcode Cloud** archives, auto-increments the build number, and uploads to App Store Connect.
6. **Sync metadata & submit:**
   - **Automated (App Store Connect API):** Run `python3 scripts/asc_sync.py --dry-run` to preview, then `python3 scripts/asc_sync.py --sync-metadata` (and optionally `--upload-screenshots`).
   - **Manual:** Paste updated copy from `APP_STORE.md` into App Store Connect, attach the Xcode Cloud build, verify availability (e.g., China mainland deselected if you don't hold an ICP filing), and submit for App Review.

---

## 4. Screenshot Automation

```bash
# Capture clean 9:41 screenshots from Simulator via XCUITest + frame into 6.9", 6.7", 6.3" RGB PNGs
./scripts/screenshots.sh

# Or re-frame existing raw captures without re-running Simulator
swift scripts/frame_screenshots.swift
```
