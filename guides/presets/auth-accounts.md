# Preset: Accounts & Authentication (Guidelines 4.8 & 5.1.1)

Add this checklist to `APP_STORE.md` whenever your app supports user accounts or third-party login.

## Guideline 4.8 — Sign in with Apple
- [ ] If you offer **any** third-party/social login (Google, GitHub, Facebook, etc.), you **must** also offer **Sign in with Apple** with equal visual prominence.
- [ ] Add the `com.apple.developer.applesignin` entitlement to your `.entitlements` file and enable it in the Apple Developer Portal.

## Guideline 5.1.1(v) — Mandatory In-App Account Deletion
- [ ] If users can create an account in your app, they **must** be able to **permanently delete their account and associated data** directly inside the app (not just "contact support" or "deactivate").
- [ ] Place the **Delete Account** action in an intuitive location (e.g., Settings → Account) with a clear confirmation dialog.
- [ ] If using Sign in with Apple, revoke the user's Sign in with Apple refresh token on the server upon deletion.

## App Review Information
- [ ] Provide a working **Demo Account** (email + password) in App Store Connect → App Review Information that does not require 2FA/SMS verification.
- [ ] Update your **Privacy Nutrition Labels** in App Store Connect to accurately match all collected identifiers (Email, Name, User ID, etc.).
