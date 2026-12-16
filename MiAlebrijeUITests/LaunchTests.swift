import XCTest

/// The app launches, shows its first screen, stays in portrait, and never asks for a permission.
final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchShowsRootScreen() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["skeleton.title"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["skeleton.title"].label, "Mi Alebrije Mágico")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "root-screen"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testStaysInPortraitWhenRotated() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["skeleton.title"].waitForExistence(timeout: 10))
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        // Nothing should happen, so there is no event to wait for: leave time for a rotation to finish.
        Thread.sleep(forTimeInterval: 2)
        let frame = app.windows.firstMatch.frame
        XCTAssertGreaterThan(frame.height, frame.width)
    }

    @MainActor
    func testNoPermissionAlert() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["skeleton.title"].waitForExistence(timeout: 10))
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssertFalse(springboard.alerts.firstMatch.waitForExistence(timeout: 2))
    }
}
