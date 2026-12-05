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

if [[ ! -d "ShipKitApp" ]]; then
  echo "This repository has already been initialized (ShipKitApp/ directory not found)." >&2
  echo "Edit project.yml and APP_STORE.md directly, then run 'make generate'." >&2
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
if [[ ! "$BUNDLE_ID" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]]; then
  echo "Error: Invalid Bundle Identifier '$BUNDLE_ID' (expected reverse-DNS format like com.yourname.myapp)." >&2
  exit 1
fi
BUNDLE_PREFIX="${BUNDLE_ID%.*}"

read -r -p "Apple Team ID (10 chars, leave blank to set later): " TEAM_ID
TEAM_ID="$(echo "$TEAM_ID" | tr '[:lower:]' '[:upper:]' | xargs)"
if [[ -n "$TEAM_ID" && ! "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "Error: Apple Team ID must be 10 uppercase letters/digits (e.g. AB12CD34EF)." >&2
  exit 1
fi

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

# Replace tokens safely using Python (handles XML/HTML escaping cleanly)
python3 - "$APP_NAME" "$DISPLAY_NAME" "$BUNDLE_ID" "$BUNDLE_PREFIX" "$TEAM_ID" <<'PY'
import html, pathlib, sys
from xml.sax.saxutils import escape as xml_escape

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
        text = text.replace("<string>ShipKitApp</string>", f"<string>{xml_escape(display_name)}</string>")
    elif path.name in {"privacy.html", "support.html"}:
        text = text.replace("ShipKitApp", html.escape(display_name))
    elif path.name == "APP_STORE.md":
        text = text.replace("| **App Name** *(30 char max)* | `ShipKitApp` |", f"| **App Name** *(30 char max)* | `{display_name}` |")
        text = text.replace("**ShipKitApp**", f"**{display_name}**")
        text = text.replace("ShipKitApp", display_name)
    else:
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
  echo "Note: xcodegen not found. Install with 'brew install xcodegen' and run 'make generate'."
fi

echo ""
echo "Done! Next steps:"
echo "  1. Run: make build && make test && make preflight"
echo "  2. Update APP_STORE.md (Subtitle, Keywords, URLs) and replace support@example.com in docs/*.html."
echo "  3. Add your 1024x1024 App Icon PNG to ${APP_NAME}/Resources/Assets.xcassets/AppIcon.appiconset/."
echo "  4. Run: make screenshots (edit Screenshots_AppStore/slides.json first)."
