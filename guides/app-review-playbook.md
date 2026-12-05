# App Review Playbook (Common Rejections & Battle-Tested Fixes)

These rules come directly from real App Store rejections. Keep them in mind before every submission.

---

## Guideline 2.3.7 — Accurate Metadata (Pricing Terms)
- **Why it happens:** Putting `"Free"`, `"100% Free"`, `"Zero Paywalls"`, or `"No Subscriptions"` in your **Subtitle**, **Promotional Text**, **Keywords**, **What's New**, **Screenshots**, or **Promotional Banners**.
- **Fix:** Remove all pricing language from those fields and graphics. Focus on concrete user value instead (e.g., `"Feeds, Naps, Diapers & Solids"`).
- **Automated guard:** `make preflight` (`python3 scripts/preflight.py`) automatically scans **App Name**, **Subtitle**, **Promotional Text**, **Keywords**, **What's New** in `APP_STORE.md`, plus `Screenshots_AppStore/slides.json` headlines and subtitles. Double-check any custom banners manually.

## Guideline 2.3.10 — Accurate Metadata (No Other Platforms)
- **Why it happens:** Mentioning `Android`, `Google Play`, `Play Store`, or `Windows` in your App Store copy or screenshot headlines.
- **Fix:** Keep all App Store copy focused on iOS / Apple platforms. `make preflight` flags competitor platform names automatically.

## Guideline 1.5 — Live Support & Privacy URLs
- **Why it happens:** Broken `404` links or leftover `example.com` URLs in App Store Connect.
- **Fix:** Host live pages (starter templates in `docs/privacy.html` and `docs/support.html`) and verify them with `python3 scripts/preflight.py --check-urls`.

## Guideline 5.1.1 / ITMS-90683 — Missing Permission Strings
- **Why it happens:** Using Camera, Photos, Location, Contacts, HealthKit, Bluetooth, Face ID, or Speech APIs without a descriptive `NS*UsageDescription` in `Info.plist`.
- **Fix:** Add a specific, user-friendly explanation in `Info.plist`. `make preflight` scans your Swift source and checks `Info.plist` automatically.

## Guideline 2.5.1 / ITMS-90809 — Deprecated `UIWebView` & Private APIs
- **Why it happens:** Referencing legacy `UIWebView` or `/System/Library/PrivateFrameworks`.
- **Fix:** Use `WKWebView` and public Apple frameworks only (`make preflight` flags these automatically).

## Guideline 2.1 — Information Needed / Incomplete App
- **Why it happens:** Reviewers can't quickly reach core features, or want proof the app works on a physical device.
- **Fix:**
  - Include clear, numbered **App Review Notes** (see Section 3 of [`APP_STORE.md`](../APP_STORE.md)).
  - If your app has progressive levels or gated content, add a subtle **Reviewer / Practice Mode** toggle or demo account.
  - If requested, record a 30–60 second unedited screen recording on a **physical iPhone** starting from app launch and attach it in App Review Information.

## Guideline 1.4.1 — Safety (Medical / Health Claims)
- **Why it happens:** Apps that log baby care, fitness, or wellness data are flagged if they offer clinical advice, fever thresholds, or choking/nutrition recommendations without regulatory clearance.
- **Fix:** Frame and build the app strictly as a **personal log/tracker**, select **Lifestyle** or **Utilities** (not **Medical**), and avoid diagnostic or clinical recommendations unless properly certified.

## Guideline 2.5.2 — Executable Code
- **Why it happens:** Downloading and executing remote scripts or bytecode.
- **Fix:** Keep any scripting/puzzle interpreters 100% bundled, sandboxed, and deterministic with a hard operation limit. Note this explicitly in App Review Notes.

## ITMS-91053 — Missing Privacy Manifest
- **Why it happens:** Using `UserDefaults`, file timestamps, disk space, or system boot time APIs without declaring required reasons in `PrivacyInfo.xcprivacy`.
- **Fix:** Include `PrivacyInfo.xcprivacy` in your main app **and every app extension** (Widgets, Watch, etc.).

## Export Compliance Prompt on Every Build
- **Why it happens:** `ITSAppUsesNonExemptEncryption` is missing from `Info.plist`.
- **Fix:** If you only use standard HTTPS/Apple OS encryption, set `<key>ITSAppUsesNonExemptEncryption</key><false/>` in `Info.plist`.

## China Mainland Availability (ICP Filing)
- **Why it happens:** Distributing in China mainland requires a Chinese ICP filing for apps with network services or certain categories, which can hold up review.
- **Fix:** Under **Pricing and Availability → Availability**, deselect **China mainland** unless you specifically hold an ICP filing.

## Asset Uploads Rejected for Transparency
- **Why it happens:** App Store Connect rejects PNGs that contain an alpha channel (RGBA).
- **Fix:** Use `make frame` (`swift scripts/frame_screenshots.swift`, which always writes RGB PNGs) or run `python3 scripts/preflight.py --fix-alpha`.
