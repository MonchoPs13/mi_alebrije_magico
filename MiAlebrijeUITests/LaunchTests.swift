import XCTest

/// The app launches into the design-system showcase, stays in portrait, never asks for a permission, and its
/// buttons meet the PDF's touch-target and selection rules (PDF §3, §11).
final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["showcase.title"].waitForExistence(timeout: 30))
        return app
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testLaunchShowsRootScreen() {
        let app = launch()
        XCTAssertEqual(app.staticTexts["showcase.title"].label, "Mi Alebrije Mágico")
        attachScreenshot(of: app, named: "showcase")
    }

    @MainActor
    func testStaysInPortraitWhenRotated() {
        let app = launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        // Nothing should happen, so there is no event to wait for: leave time for a rotation to finish.
        Thread.sleep(forTimeInterval: 2)
        let frame = app.windows.firstMatch.frame
        XCTAssertGreaterThan(frame.height, frame.width)
    }

    @MainActor
    func testNoPermissionAlert() {
        _ = launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssertFalse(springboard.alerts.firstMatch.waitForExistence(timeout: 2))
    }

    @MainActor
    func testButtonsMeetTouchTargets() {
        let app = launch()
        let next = app.buttons["showcase.next"]
        XCTAssertEqual(next.label, "Siguiente", "VoiceOver reads the words, not the arrow")
        XCTAssertGreaterThanOrEqual(next.frame.height, 64, "PDF §3: primary buttons are at least 64 pt tall")
        for identifier in ["showcase.undo", "showcase.clearAll"] {
            let frame = app.buttons[identifier].frame
            XCTAssertGreaterThanOrEqual(frame.width, 56, "PDF §3: secondary buttons are at least 56 × 56 pt")
            XCTAssertGreaterThanOrEqual(frame.height, 56)
        }
        for slot in ["head", "body", "wings", "tail"] {
            let frame = app.buttons["showcase.category.\(slot)"].frame
            XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, "Nothing tappable below 44 pt")
        }
    }

    @MainActor
    func testSelectedCategoryIsNotShownByColorAlone() {
        let app = launch()
        let head = app.buttons["showcase.category.head"]
        let wings = app.buttons["showcase.category.wings"]
        XCTAssertTrue(head.isSelected)
        XCTAssertFalse(wings.isSelected)
        wings.tap()
        XCTAssertTrue(wings.waitForSelection())
        XCTAssertFalse(head.isSelected)
        attachScreenshot(of: app, named: "showcase-wings-selected")
    }

    @MainActor
    func testLayoutAndMotionSection() {
        let app = launch()
        let shake = app.buttons["showcase.shake"]
        for _ in 0..<4 where !shake.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(shake.isHittable)
        shake.tap()
        XCTAssertTrue(shake.exists, "Shaking moves the view but leaves it in place")
        attachScreenshot(of: app, named: "showcase-layout-and-motion")
    }
}

extension XCUIElement {
    /// Waits until the element reports the selected trait, which VoiceOver reads as "seleccionado".
    @MainActor
    fileprivate func waitForSelection(timeout: TimeInterval = 5) -> Bool {
        let selected = NSPredicate(format: "isSelected == true")
        let expectation = XCTNSPredicateExpectation(predicate: selected, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
