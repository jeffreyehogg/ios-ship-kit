# Preset: Paid Apps & StoreKit 2 Subscriptions (Guideline 3.1.2)

Add this checklist to `APP_STORE.md` whenever your app includes In-App Purchases or Auto-Renewable Subscriptions.

## Required UI Elements (Rejections Happen Without These)
- [ ] **Restore Purchases button** visible on the paywall and/or Settings screen (`AppStore.sync()`).
- [ ] **Clear pricing & billing period** fetched dynamically from StoreKit `Product.displayPrice` (never hardcode prices).
- [ ] **Functional Privacy Policy & Terms of Use (EULA) links** directly on the paywall screen AND in your App Store Description (or link to Apple's Standard EULA: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`).
- [ ] **Auto-renewal disclosure** clearly explaining renewal cadence, trial duration (if any), and how to cancel in iOS Settings.

## App Store Connect Submission Checklist
- [ ] Create all IAP / Subscription products in App Store Connect **before** submitting your first version.
- [ ] Attach the new IAPs/Subscriptions to the App Store Version submission (they must be submitted *with* the binary on v1.0).
- [ ] Verify StoreKit Configuration file (`.storekit`) is used for local testing only and not shipped as a mock in Release builds.
- [ ] In **App Review Notes**, explain how to test the paywall and verify unlocked features.
