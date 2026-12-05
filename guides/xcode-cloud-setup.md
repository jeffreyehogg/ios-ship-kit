# Xcode Cloud Setup (5-Minute One-Time Setup)

Xcode Cloud is included with your Apple Developer Program membership (25 compute hours/month free). Once connected, **every `git push origin main` automatically builds, signs, increments the build number, and uploads your app to App Store Connect.**

---

## Step 1: Create Your App in App Store Connect
1. Go to [App Store Connect](https://appstoreconnect.apple.com) → **Apps** → **+** → **New App**.
2. Pick **iOS**, enter your **App Name**, select your **Bundle ID** (matching `project.yml`), enter any unique SKU, and click **Create**. *(If your Bundle ID isn't listed yet, register it in Apple Developer → Identifiers, or open your `.xcodeproj` in Xcode once with your Team ID set so Automatic Signing creates it.)*
3. Copy the numeric **Apple ID** (under *App Information → General Information*) into [`APP_STORE.md`](../APP_STORE.md).

---

## Step 2: Connect Xcode Cloud
1. Make sure your **Team ID** is set in `project.yml` (via `./scripts/init.sh`) and run `make generate`.
2. Open your `.xcodeproj` in Xcode.
3. Open the **Report Navigator** (`⌘9`) → click the **Cloud** tab → **Create Workflow**.
4. Grant Xcode Cloud access to your Git repository.

---

## Step 3: Set Up the Release Workflow
In the workflow editor, set these 3 things:
1. **Start Condition:** Branch Changes → `main`.
2. **Environment:** Latest Release Xcode + Latest Release macOS.
3. **Action → Archive (iOS):**
   - Scheme: Your app scheme.
   - **Deployment Preparation:** Select **App Store Connect** *(this automatically signs and uploads to App Store Connect & TestFlight)*.

Save the workflow — you're done!

---

## Tips
- **Build numbers:** Xcode Cloud auto-increments your build number on every push. You only bump `MARKETING_VERSION` (e.g., `1.0.0` → `1.1.0`) in `project.yml` when starting a new App Store version.
- **Keep `.xcodeproj` committed:** Committing the generated `.xcodeproj` makes Xcode Cloud builds start immediately without installing XcodeGen in CI. (If you prefer to gitignore `.xcodeproj`, uncomment the `xcodegen` lines in [`ci_scripts/ci_post_clone.sh`](../ci_scripts/ci_post_clone.sh).)
