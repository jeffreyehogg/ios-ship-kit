#!/usr/bin/env bash
# Xcode Cloud Post-Clone Script
# Runs automatically after Xcode Cloud clones your repository.
# Docs: https://developer.apple.com/documentation/xcode/writing-custom-build-scripts

set -euo pipefail

echo "=== ShipKit Xcode Cloud Post-Clone ==="
echo "Branch: ${CI_BRANCH:-unknown} | Commit: ${CI_COMMIT:-unknown} | Build: ${CI_BUILD_NUMBER:-local}"

# If your repo does not commit the generated .xcodeproj, uncomment below to generate it in Xcode Cloud:
# if ! command -v xcodegen >/dev/null 2>&1; then
#   echo "Installing XcodeGen via Homebrew..."
#   brew install xcodegen
# fi
# cd "${CI_PRIMARY_REPOSITORY_PATH:-.}"
# xcodegen generate

echo "Post-clone complete."
