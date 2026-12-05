# AGENTS.md — AI Coding Agent & Developer Guide

Rules and commands for AI agents (Claude Code, Cursor, Codex, Antigravity) and developers working in this iOS repo.

## 1. Key Rules

- **Never hand-edit `.xcodeproj/project.pbxproj`.** Always edit [`project.yml`](project.yml) and run `make generate` (`xcodegen generate`).
- **Swift 6 strict concurrency** (`SWIFT_STRICT_CONCURRENCY: complete`) is enabled across all targets.
- **[`APP_STORE.md`](APP_STORE.md) is the single source of truth** for App Store copy, release history, App Review notes, and analytics.

## 2. Everyday Commands

```bash
make generate      # Regenerate .xcodeproj after adding/removing files or editing project.yml
make build         # Build for iOS Simulator
make test          # Run unit tests on an available iPhone Simulator
make preflight     # Check metadata limits, Guideline 2.3.7, version sync, privacy & PNGs
make screenshots   # Capture 9:41 screenshots + frame 6.9", 6.7", 6.3" RGB PNGs
```

## 3. Release Checklist (Before Every Push to `main`)

1. Read [`APP_STORE.md`](APP_STORE.md) and draft updated `What's New` (plus `Promotional Text`, `Keywords`, or `Description` if features changed).
2. **Enforce App Review guardrails:**
   - **Guideline 2.3.7:** Never put pricing words (`Free`, `No Paywall`, `No Subscriptions`, `$0`) in Subtitle, Promotional Text, Keywords, What's New, Screenshots, or Banners.
   - **Version sync:** Keep `MARKETING_VERSION` identical across the main app and any extensions (Widgets, Watch, etc.) in `project.yml`.
   - **Privacy:** Keep `PrivacyInfo.xcprivacy` in every non-test target (`ITMS-91053`).
3. Append the new version to **Release History & Changelog** in `APP_STORE.md`.
4. Run `make generate && make build && make test && make preflight` (must exit `0` with zero errors).
5. Commit and push to `origin/main` — **Xcode Cloud** automatically archives, increments the build number, and uploads to App Store Connect.
6. Submit in App Store Connect (or run `make status` / `make sync` if the optional App Store Connect API is configured).
