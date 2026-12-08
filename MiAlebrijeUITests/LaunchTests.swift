import XCTest

/// The app launches, shows its first screen, and never asks for a permission.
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
