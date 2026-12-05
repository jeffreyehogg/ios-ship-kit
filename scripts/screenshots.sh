#!/usr/bin/env bash
# Automated clean 9:41 Simulator screenshot capture + native CoreGraphics framing.
#
# Usage:
#   ./scripts/screenshots.sh [Simulator Name]
# Example:
#   ./scripts/screenshots.sh "iPhone 16 Pro Max"

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# Detect Xcode project & scheme automatically
XCODEPROJ="$(find . -maxdepth 1 -name '*.xcodeproj' -print -quit | sed 's|^\./||')"
if [[ -z "$XCODEPROJ" ]]; then
  echo "No .xcodeproj found — running xcodegen generate..."
  xcodegen generate
  XCODEPROJ="$(find . -maxdepth 1 -name '*.xcodeproj' -print -quit | sed 's|^\./||')"
fi
SCHEME="${XCODEPROJ%.xcodeproj}"
UI_TEST_TARGET="${SCHEME}UITests"
RAW_DIR="${ROOT_DIR}/Screenshots_AppStore/raw"
mkdir -p "$RAW_DIR"

# Choose simulator (user arg or auto-detect newest available Pro Max / Pro iPhone)
SIM_NAME="${1:-}"
if [[ -z "$SIM_NAME" ]]; then
  SIM_NAME="$(xcrun simctl list devices available iPhone | grep -E 'iPhone [0-9]+ Pro Max' | tail -n 1 | sed -E 's/^[[:space:]]+([^(]+) \(.*/\1/' | xargs || true)"
fi
if [[ -z "$SIM_NAME" ]]; then
  SIM_NAME="$(xcrun simctl list devices available iPhone | grep -E 'iPhone [0-9]+' | tail -n 1 | sed -E 's/^[[:space:]]+([^(]+) \(.*/\1/' | xargs || true)"
fi
if [[ -z "$SIM_NAME" ]]; then
  echo "Error: No available iPhone Simulator found. Install an iOS Simulator runtime in Xcode." >&2
  exit 1
fi

SIM_UDID="$(xcrun simctl list devices available | grep -F "${SIM_NAME} (" | head -n 1 | sed -E 's/.*\(([0-9A-F-]+)\).*/\1/')"
echo "=== Capturing Screenshots on ${SIM_NAME} (${SIM_UDID}) ==="

# Boot simulator and apply Apple marketing 9:41 status bar
xcrun simctl boot "$SIM_UDID" 2>/dev/null || true
xcrun simctl bootstatus "$SIM_UDID" -b
xcrun simctl status_bar "$SIM_UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100

cleanup() {
  xcrun simctl status_bar "$SIM_UDID" clear 2>/dev/null || true
}
trap cleanup EXIT

# Run UI test target with SCREENSHOT_OUTPUT_DIR so raw captures land in Screenshots_AppStore/raw/
TEST_RUNNER_SCREENSHOT_OUTPUT_DIR="$RAW_DIR" \
  xcodebuild test \
  -project "$XCODEPROJ" \
  -scheme "$SCHEME" \
  -destination "platform=iOS Simulator,id=${SIM_UDID}" \
  -only-testing:"${UI_TEST_TARGET}" \
  CODE_SIGNING_ALLOWED=NO

echo ""
echo "=== Framing App Store Screenshots (6.9\", 6.7\", 6.3\" RGB PNGs) ==="
swift "${ROOT_DIR}/scripts/frame_screenshots.swift"

echo ""
echo "=== Verifying RGB PNGs via Preflight ==="
python3 "${ROOT_DIR}/scripts/preflight.py"
