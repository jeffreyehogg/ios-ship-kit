# Xcode Cloud Setup Guide (Zero-Maintenance iOS CI/CD)

Xcode Cloud is included with the Apple Developer Program (25 compute hours/month free) and eliminates manual code signing, provisioning profiles, and local archiving.

Once wired up, shipping a new build to TestFlight and App Store Connect is just `git push origin main`.

---

## 1. Create the App Record in App Store Connect

1. Open [App Store Connect](https://appstoreconnect.apple.com) → **My Apps** → **+** → **New App**.
2. Select **iOS**, enter your **App Name**, select your **Bundle ID** (matching `project.yml`), enter a SKU, and click **Create**.
3. Copy the numeric **App ID** (from *App Information → General Information → Apple ID*) into [`APP_STORE.md`](../APP_STORE.md).

---

## 2. Connect Xcode Cloud to Your Git Repository

1. Open your `.xcodeproj` in Xcode (run `xcodegen generate` first).
2. Ensure your **Team ID** is set in `project.yml` and Signing is set to **Automatic**.
3. Open the **Report Navigator** (`⌘9`) → **Cloud** tab → **Create Workflow**.
4. Grant Xcode Cloud access to your GitHub / GitLab / Bitbucket repository.

---

## 3. Configure the Default Release Workflow

Configure these 4 settings on your workflow:

1. **Start Condition:** Branch Changes → `main`.
2. **Environment:** Latest Release Xcode + Latest Release macOS.
3. **Action — Archive (iOS):**
   - Scheme: Your main app scheme.
   - **Deployment Preparation:** **App Store Connect** (this automatically signs for distribution and uploads directly to App Store Connect / TestFlight).
4. **Post-Action (Optional):** Add **TestFlight External Testing** or **Internal Testing** if you want automatic tester distribution.

---

## 4. Build Number Auto-Increment

Xcode Cloud automatically manages `CFBundleVersion` (`CURRENT_PROJECT_VERSION`) using its monotonically increasing `CI_BUILD_NUMBER`. You only need to bump `MARKETING_VERSION` (e.g., `1.0.0` → `1.1.0`) in `project.yml` when starting a new App Store version.

---

## 5. Tracking `.xcodeproj` vs. Generating in `ci_post_clone.sh`

- **Recommended (Fastest):** Commit the generated `.xcodeproj` after running `xcodegen generate`. Xcode Cloud starts archiving immediately without installing Homebrew packages.
- **Alternative (Gitignore `.xcodeproj`):** Uncomment the `xcodegen` block in [`ci_scripts/ci_post_clone.sh`](../ci_scripts/ci_post_clone.sh) so Xcode Cloud generates the project right after cloning.
