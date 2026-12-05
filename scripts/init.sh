#!/usr/bin/env bash
# Interactive bootstrapper for iOS Ship Kit.
# Renames ShipKitApp, updates Bundle ID, Team ID, and regenerates the Xcode project.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f "project.yml" ]]; then
  echo "Error: Run this script from an ios-ship-kit repository root." >&2
  exit 1
fi

echo "=== iOS Ship Kit Initializer ==="
read -r -p "App Target Name (PascalCase, e.g. FocusFlow) [ShipKitApp]: " APP_NAME
APP_NAME="${APP_NAME:-ShipKitApp}"

if [[ ! "$APP_NAME" =~ ^[A-Za-z][A-Za-z0-9]*$ ]]; then
  echo "Error: App Target Name must be alphanumeric and start with a letter." >&2
  exit 1
fi

DEFAULT_BUNDLE="com.example.$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]')"
read -r -p "Bundle Identifier (e.g. com.yourname.focusflow) [$DEFAULT_BUNDLE]: " BUNDLE_ID
BUNDLE_ID="${BUNDLE_ID:-$DEFAULT_BUNDLE}"
BUNDLE_PREFIX="${BUNDLE_ID%.*}"

read -r -p "Apple Team ID (10 chars, leave blank to set later): " TEAM_ID
read -r -p "Display Name (App Store Name) [$APP_NAME]: " DISPLAY_NAME
DISPLAY_NAME="${DISPLAY_NAME:-$APP_NAME}"

echo ""
echo "Applying configuration:"
echo "  Target Name:  $APP_NAME"
echo "  Display Name: $DISPLAY_NAME"
echo "  Bundle ID:    $BUNDLE_ID"
echo "  Team ID:      ${TEAM_ID:-<unset>}"
echo ""

# Rename source directories if APP_NAME changed
if [[ "$APP_NAME" != "ShipKitApp" ]]; then
  [[ -d "ShipKitApp" ]] && mv "ShipKitApp" "$APP_NAME"
  [[ -d "ShipKitAppTests" ]] && mv "ShipKitAppTests" "${APP_NAME}Tests"
  [[ -d "ShipKitAppUITests" ]] && mv "ShipKitAppUITests" "${APP_NAME}UITests"
  [[ -f "${APP_NAME}/ShipKitApp.swift" ]] && mv "${APP_NAME}/ShipKitApp.swift" "${APP_NAME}/${APP_NAME}.swift"
  [[ -f "${APP_NAME}Tests/ShipKitAppTests.swift" ]] && mv "${APP_NAME}Tests/ShipKitAppTests.swift" "${APP_NAME}Tests/${APP_NAME}Tests.swift"
  [[ -f "${APP_NAME}UITests/ShipKitAppUITests.swift" ]] && mv "${APP_NAME}UITests/ShipKitAppUITests.swift" "${APP_NAME}UITests/${APP_NAME}UITests.swift"
  rm -rf "ShipKitApp.xcodeproj"
fi

# Replace tokens safely using Python (avoids BSD/GNU sed incompatibilities)
python3 - "$APP_NAME" "$DISPLAY_NAME" "$BUNDLE_ID" "$BUNDLE_PREFIX" "$TEAM_ID" <<'PY'
import pathlib, sys

app_name, display_name, bundle_id, bundle_prefix, team_id = sys.argv[1:6]
root = pathlib.Path(".")

files = [
    root / "project.yml",
    root / "AGENTS.md",
    root / "APP_STORE.md",
    root / ".env.asc.example",
    root / "docs" / "privacy.html",
    root / "docs" / "support.html",
    root / app_name / f"{app_name}.swift",
    root / app_name / "ContentView.swift",
    root / app_name / "Resources" / "Info.plist",
    root / f"{app_name}Tests" / f"{app_name}Tests.swift",
    root / f"{app_name}UITests" / f"{app_name}UITests.swift",
]

for path in files:
    if not path.exists():
        continue
    text = path.read_text(encoding="utf-8")
    text = text.replace("com.example.shipkit", bundle_id)
    text = text.replace("bundleIdPrefix: com.example", f"bundleIdPrefix: {bundle_prefix}")
    if path.name == "Info.plist":
        text = text.replace("<string>ShipKitApp</string>", f"<string>{display_name}</string>")
    text = text.replace("ShipKitApp", app_name)
    if team_id:
        text = text.replace('DEVELOPMENT_TEAM: ""', f'DEVELOPMENT_TEAM: "{team_id}"')
        text = text.replace("YOUR_TEAM_ID", team_id)
    path.write_text(text, encoding="utf-8")
PY

if command -v xcodegen >/dev/null 2>&1; then
  echo "Running xcodegen generate..."
  xcodegen generate
else
  echo "Note: xcodegen not found. Install with 'brew install xcodegen' and run 'xcodegen generate'."
fi

echo ""
echo "Done! Next steps:"
echo "  1. Run: make build && make test && make preflight"
echo "  2. Update APP_STORE.md with your Subtitle, Keywords, and URLs."
echo "  3. Run: make screenshots (edit Screenshots_AppStore/slides.json first)."
