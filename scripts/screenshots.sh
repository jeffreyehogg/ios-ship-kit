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

# Resolve Simulator name & UDID cleanly from simctl JSON (handles newest iOS runtime & exact matches)
REQUESTED_SIM="${1:-}"
SIM_INFO="$(python3 - "$REQUESTED_SIM" <<'PY'
import json, re, subprocess, sys

requested = sys.argv[1].strip()
data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"], text=True))

def runtime_key(rt: str) -> tuple[int, ...]:
    nums = [int(n) for n in re.findall(r"\d+", rt)]
    return tuple(nums)

candidates = []
for rt, devices in data.get("devices", {}).items():
    if "iOS" not in rt:
        continue
    for d in devices:
        if not d.get("isAvailable"):
            continue
        name = d.get("name", "")
        if "iPhone" not in name:
            continue
        candidates.append((runtime_key(rt), name, d["udid"]))

if not candidates:
    sys.exit(2)

if requested:
    exact = [c for c in candidates if c[1] == requested]
    if not exact:
        sys.exit(3)
    exact.sort(key=lambda c: c[0])
    _, name, udid = exact[-1]
else:
    pro_max = [c for c in candidates if "Pro Max" in c[1]]
    pool = pro_max or candidates
    pool.sort(key=lambda c: (c[0], c[1]))
    _, name, udid = pool[-1]

print(f"{name}|{udid}")
PY
)" || {
  rc=$?
  if [[ "$rc" -eq 3 ]]; then
    echo "Error: Simulator '${REQUESTED_SIM}' not found among available iPhone simulators." >&2
    echo "Run 'xcrun simctl list devices available iPhone' to see installed simulators." >&2
  else
    echo "Error: No available iPhone Simulator found. Install an iOS Simulator runtime in Xcode." >&2
  fi
  exit 1
}

SIM_NAME="${SIM_INFO%%|*}"
SIM_UDID="${SIM_INFO#*|}"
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
