# App Store Connect Metadata & Release Log

This document is the single source of truth for **ShipKitApp** App Store Connect copy, categories, screenshots, App Review notes, release history, and analytics.

> **For AI Agents & Developers:** Whenever preparing a release or deployment, read this file, propose updated App Store copy (`What's New`, `Promotional Text`, `Keywords`, and `Description` if features changed), run `python3 scripts/preflight.py`, and append the new version to the **Release History & Changelog** below. Never include pricing references (`Free`, `100% Free`, `No Paywall`, `No Subscriptions`) in the Subtitle, Promotional Text, Keywords, What's New, Screenshots, or Banners (App Store Review Guideline 2.3.7).

---

## 1. App Store Connect Reference

| Field | Value |
| :--- | :--- |
| **App Name** *(30 char max)* | `ShipKitApp` |
| **Subtitle** *(30 char max)* | `Fast, Calm iOS Companion` |
| **App ID** | `YOUR_APP_ID` |
| **Bundle ID** | `com.example.shipkit` |
| **Team ID** | `YOUR_TEAM_ID` |
| **Current Version** | `1.0.0` |
| **Primary Category** | `Utilities` |
| **Secondary Category** | `Productivity` |
| **Age Rating** | `4+` |
| **Copyright** | `© 2026 Your Name` |
| **Support URL** | `https://example.com/support` |
| **Marketing URL** | `https://example.com` |
| **Privacy Policy URL** | `https://example.com/privacy` |
| **Pricing & Availability** | Free — keep **China mainland** deselected unless you hold an ICP filing |
| **Privacy Nutrition Label** | Data Not Collected |
| **Export Compliance** | `ITSAppUsesNonExemptEncryption = false` |
| **Screenshots (per size)** | `6.9_inch_*` (`1320×2868`), `6.7_inch_*` (`1290×2796`), `6.3_inch_*` (`1206×2622`) — RGB PNG, no alpha |

---

## 2. Current App Store Copy (`v1.0.0` — Guideline 2.3.7 Compliant)

### Subtitle
<!-- Max 30 characters. No pricing terms. -->
```text
Fast, Calm iOS Companion
```

### Promotional Text
<!-- Max 170 characters. Editable anytime without App Review. No pricing terms. -->
```text
A clean, focused iOS experience designed for speed and clarity. Works offline on your device with no account required—just open and get started.
```

### Keywords
<!-- Max 100 characters. Comma-separated with NO spaces after commas. No pricing terms. -->
```text
productivity,utilities,checklist,planner,offline,minimal,simple,tracker,notes,focus
```

### Description
<!-- Max 4000 characters. -->
```text
ShipKitApp gives you a calm, focused experience right on your iPhone—ready the second you open it.

DESIGNED FOR CLARITY
• Clean, native SwiftUI interface built for speed and everyday comfort.
• Zero clutter, zero distractions, and effortless one-handed navigation.

PRIVATE & OFFLINE BY DEFAULT
• Works completely offline on your device with no account or sign-up required.
• Your data stays private on your iPhone—no third-party tracking or ads.

Open ShipKitApp and get started in seconds.
```

### What's New
<!-- Max 4000 characters. Displayed in App Store Connect starting with v1.0.1+. -->
```text
• Initial release with a clean, native SwiftUI experience built for iOS.
• Works completely offline with no account or setup required.
```

---

## 3. App Review Information (Guideline 2.1 Template)

Paste into **App Store Connect → App Review Information → Notes** (and attach a short physical-device screen recording if requested):

```text
Thank you for reviewing ShipKitApp!

1. Purpose & Core Experience:
ShipKitApp is a focused native iOS utility built with SwiftUI. Users can launch the app and immediately use all core features without creating an account.

2. Setup & Reviewer Access:
No login credentials, backend setup, or sample files are required. All features work immediately offline on launch.
(If your app has gated features or accounts, add demo credentials or a Reviewer Unlock toggle here.)

3. External Services & Privacy:
ShipKitApp operates 100% on-device with no third-party tracking SDKs, no remote code execution (Guideline 2.5.2 compliant), and no non-exempt encryption (ITSAppUsesNonExemptEncryption = false).

4. Regional Differences:
None. The app functions identically across all selected storefronts.
```

---

## 4. Resolution Center Reply Templates

### Guideline 2.3.7 (Accurate Metadata — Pricing Terms)
```text
Hello App Review Team,

Thank you for your feedback. We have resolved the Guideline 2.3.7 (Accurate Metadata) issue by removing all pricing references from the Subtitle, Promotional Text, Keywords, What's New, and all App Store screenshots and banners.

Thank you for reviewing our updated submission!
```

---

## 5. Release History & Changelog

### `1.0.0` *(Initial Release)*
- Initial SwiftUI + Swift 6 release managed via XcodeGen and Xcode Cloud.
- Privacy manifest (`PrivacyInfo.xcprivacy`) and export compliance (`ITSAppUsesNonExemptEncryption = false`) configured.

---

## 6. Formal App Store Update Checklist

1. **Bump Version:** Update `MARKETING_VERSION` across all targets in [`project.yml`](project.yml) and run `xcodegen generate`.
2. **Verify Build & Tests:**
   - `xcodebuild -project ShipKitApp.xcodeproj -scheme ShipKitApp -destination 'generic/platform=iOS Simulator' build`
   - `xcodebuild -project ShipKitApp.xcodeproj -scheme ShipKitApp -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -only-testing:ShipKitAppTests test`
3. **Update `APP_STORE.md` & Run Preflight:**
   - Update `What's New`, `Promotional Text`, `Keywords`, `Description`, and **Release History & Changelog**.
   - Run `python3 scripts/preflight.py` and fix any warnings/errors.
4. **Refresh Screenshots (if UI changed):**
   - Run `./scripts/screenshots.sh` (captures clean 9:41 screenshots + frames into `6.9"`, `6.7"`, `6.3"` RGB PNGs).
5. **Ship via Xcode Cloud:**
   - Commit and push to `origin/main` (Xcode Cloud archives, auto-increments the build number, and uploads to App Store Connect).
6. **Sync Metadata & Submit:**
   - Run `python3 scripts/asc_sync.py --dry-run` → `python3 scripts/asc_sync.py --sync-metadata` (or paste copy manually from Section 2).
   - Attach the processed Xcode Cloud build, verify availability, and submit for Apple App Review.

---

## 7. App Store Analytics Log

| Date | Live Version | Impressions | Product Page Views | First-Time Downloads | Redownloads | Conversion | Updates | Notes |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| YYYY-MM-DD | `1.0.0` | — | — | — | — | — | — | Initial launch baseline. |
