---
name: ios-appstore-ship
description: AI-native workflow for building, validating, screenshotting, and shipping iOS apps to the Apple App Store using XcodeGen, Xcode Cloud, APP_STORE.md, and the App Store Connect API.
---

# iOS App Store Ship Skill

Use this skill whenever preparing an iOS release, bumping versions, drafting App Store Connect metadata, generating App Store screenshots, responding to App Review rejections, or syncing metadata via the App Store Connect API.

## Core Principles

1. **Single Source of Truth (`APP_STORE.md`)**: Always read and update `APP_STORE.md` before any release. Keep `Subtitle`, `Promotional Text`, `Keywords`, `Description`, `What's New`, `Release History`, and `Analytics Log` in sync.
2. **Never Hand-Edit `.xcodeproj`**: When `project.yml` is present, make all target, file, and version changes in `project.yml` and regenerate via `xcodegen generate`.
3. **Enforce App Review Guardrails Before Pushing**:
   - **Guideline 2.3.7**: Never put pricing references (`Free`, `100% Free`, `No Paywall`, `No Subscriptions`, `$0`) in Subtitle, Promotional Text, Keywords, What's New, Screenshots, or Banners.
   - **Character Limits**: App Name ≤ 30, Subtitle ≤ 30, Promotional Text ≤ 170, Keywords ≤ 100 (comma-separated, no spaces after commas), Description ≤ 4000, What's New ≤ 4000.
   - **Version Sync**: Keep `MARKETING_VERSION` identical across the main app and all extensions (WidgetKit, watchOS, etc.).
   - **Privacy & Export Compliance**: Ensure `PrivacyInfo.xcprivacy` exists in every non-test target (ITMS-91053) and `ITSAppUsesNonExemptEncryption` is explicitly set in `Info.plist`.
   - **Assets**: App Store PNGs must have **no alpha channel** (RGB PNG) and match Apple's exact pixel dimensions (`1320×2868` for 6.9", `1290×2796` for 6.7", `1206×2622` for 6.3").
   - **China Mainland**: Remind the developer to keep China mainland deselected in Pricing & Availability unless they hold an ICP filing.

## Standard Release Loop

*(When a `Makefile` is present, prefer `make generate`, `make build`, `make test`, `make preflight`, `make screenshots`, `make status`, `make dry-run`, and `make sync`.)*

1. **Inspect & Plan**: Read `APP_STORE.md` and `git log` since the last release tag/version.
2. **Bump Version**: Update `MARKETING_VERSION` in `project.yml` (all targets) and run `make generate` (`xcodegen generate`).
3. **Build & Test**:
   - Run `make build` and `make test` (or `xcodebuild` with `CODE_SIGNING_ALLOWED=NO` for unsigned Simulator builds).
4. **Update `APP_STORE.md`**:
   - Draft concise, benefit-driven `What's New` bullets and update `Promotional Text` / `Description` / `Keywords` if needed.
   - Append the new version to **Release History & Changelog**.
5. **Preflight Check**: Run `make preflight` (`python3 scripts/preflight.py`, must exit `0` with zero errors).
6. **Screenshots (if UI changed)**: Run `make screenshots` (`./scripts/screenshots.sh`) or `make frame` (`swift scripts/frame_screenshots.swift`).
7. **Ship Build**: Commit and push to `origin/main` to trigger **Xcode Cloud** archive & upload.
8. **Sync Metadata (Optional API)**:
   - Run `make dry-run` (`python3 scripts/asc_sync.py --dry-run`) to preview changes.
   - Run `make sync` (`python3 scripts/asc_sync.py --sync-metadata`) and `--upload-screenshots --replace-screenshots` if updated.
   - Check build processing status with `make status` (`python3 scripts/asc_sync.py --status`).

## Handling App Review Rejections

When the user pastes an App Review rejection:
1. Identify the exact Guideline code (e.g., `2.1`, `2.3.7`, `1.4.1`, `3.1.2`, `4.8`, `5.1.1(v)`).
2. Fix the root cause in code/metadata/screenshots.
3. Draft a calm, factual, point-by-point **Resolution Center Reply** in `APP_STORE.md` referencing the exact changes made.
4. Re-run `python3 scripts/preflight.py` before resubmitting.
