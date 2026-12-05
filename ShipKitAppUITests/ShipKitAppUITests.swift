import XCTest

@MainActor
final class ShipKitAppUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCaptureAppStoreScreenshots() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui_testing", "-screenshot_mode"]
        app.launch()

        // Wait for root screen to render
        XCTAssertTrue(app.navigationBars["ShipKit"].waitForExistence(timeout: 5))
        saveScreenshot(named: "1_Home")

        // Tap a checklist item to show interactive state
        let preflightStep = app.buttons["step_preflight"]
        if preflightStep.exists {
            preflightStep.tap()
        }
        saveScreenshot(named: "2_Interactive")
    }

    private func saveScreenshot(named name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        // Also write directly to a known directory if SCREENSHOT_OUTPUT_DIR is passed via launchEnvironment
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_OUTPUT_DIR"], !dir.isEmpty {
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            do {
                try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
                try screenshot.pngRepresentation.write(to: url)
            } catch {
                XCTFail("Failed to save raw screenshot '\(name)' to \(url.path): \(error.localizedDescription)")
            }
        }
    }
}
