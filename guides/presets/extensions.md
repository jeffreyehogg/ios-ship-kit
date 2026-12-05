# Preset: WidgetKit, Live Activities, WatchOS & CarPlay Extensions

Multi-target apps are one of the most common sources of Xcode Cloud upload errors. Follow these rules in `project.yml`.

## 1. Keep Versions Strictly Synced
Every app extension (`WidgetKit`, `WatchOS`, `NotificationService`, etc.) **must** share the exact same `MARKETING_VERSION` as the main iOS app target.
- `python3 scripts/preflight.py` verifies `MARKETING_VERSION` consistency across all targets in `project.yml`.

## 2. Shared Data via App Groups
To share SwiftData, `UserDefaults`, or files between your app and a Widget/Live Activity:
1. Enable **App Groups** (`group.com.yourname.yourapp`) on both the main target and the extension target in your `.entitlements` files.
2. Register the App Group in the Apple Developer Portal for both Bundle IDs.

## 3. Privacy Manifest in Every Target
Include `PrivacyInfo.xcprivacy` in **every** extension target that accesses `UserDefaults(suiteName:)` or file timestamps — otherwise App Store Connect will email an **ITMS-91053** warning/rejection.

## 4. Example `project.yml` Widget Extension Target
```yaml
  ShipKitAppWidgetsExtension:
    type: app-extension
    platform: iOS
    sources:
      - path: ShipKitAppWidgets
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.example.shipkit.widgets
        INFOPLIST_FILE: ShipKitAppWidgets/Info.plist
        CODE_SIGN_ENTITLEMENTS: ShipKitAppWidgets/ShipKitAppWidgets.entitlements
        MARKETING_VERSION: "1.0.0"
        CURRENT_PROJECT_VERSION: 1
        SWIFT_VERSION: "6.0"
        SWIFT_STRICT_CONCURRENCY: complete
        CODE_SIGN_STYLE: Automatic
```
And embed it inside the main app target's `dependencies`:
```yaml
    dependencies:
      - target: ShipKitAppWidgetsExtension
        embed: true
```
