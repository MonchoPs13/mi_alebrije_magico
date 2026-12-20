import XCTest

/// The app launches into the design-system showcase, stays in portrait, never asks for a permission, and its
/// buttons meet the PDF's touch-target and selection rules (PDF §3, §11).
final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += arguments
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
        reveal(shake, in: app)
        shake.tap()
        XCTAssertTrue(shake.exists, "Shaking moves the view but leaves it in place")
        attachScreenshot(of: app, named: "showcase-layout-and-motion")
    }

    @MainActor
    func testToastsShowAndHide() {
        let app = launch()
        let message = app.staticTexts["toast.message"]
        app.buttons["showcase.save"].tap()
        XCTAssertTrue(message.waitForExistence(timeout: 5))
        XCTAssertEqual(message.label, "¡Guardado!")
        XCTAssertTrue(message.waitForNonExistence(timeout: 8), "PDF §5: the toast disappears after 3 s")

        let camera = app.buttons["showcase.camera"]
        reveal(camera, in: app)
        camera.tap()
        let action = app.buttons["toast.action"]
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        XCTAssertEqual(action.label, "Ver Mis fotos")
        attachScreenshot(of: app, named: "toast-photo-saved")
        action.tap()
        XCTAssertTrue(message.waitForNonExistence(timeout: 3), "The toast's button closes it")
    }

    @MainActor
    func testMessagesAtLargestTextSize() {
        // Accessibility Medium is the largest size the app allows (PDF §11).
        let app = launch(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        let fact = app.descendants(matching: .any)["showcase.fact"]
        reveal(fact, in: app)
        XCTAssertTrue(fact.label.contains("1936"), "VoiceOver reads the whole fact with its title")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(fact.frame.maxX, window.maxX, "The card fits the width and wraps instead")
        XCTAssertGreaterThan(fact.frame.height, 150, "The card grows with the text")
        let tip = app.staticTexts["showcase.ghostTip"]
        XCTAssertEqual(tip.label, "¡Dale color a tu alebrije!")
        attachScreenshot(of: app, named: "messages-accessibility-medium")
    }

    @MainActor
    func testBarsAndIdentity() {
        let app = launch()
        let gallery = app.buttons.matching(identifier: "topBar.gallery").firstMatch
        reveal(gallery, in: app)
        XCTAssertEqual(gallery.label, "Galería", "VoiceOver reads the word, not the house")
        XCTAssertGreaterThanOrEqual(gallery.frame.height, 56, "PDF §3: secondary buttons are at least 56 pt")
        let profiles = app.descendants(matching: .any).matching(identifier: "topBar.profile")
        XCTAssertEqual(profiles.element(boundBy: 0).label, "Xóchitl")
        XCTAssertEqual(profiles.element(boundBy: 1).label, "Invitado")

        let field = app.textFields["showcase.name"]
        reveal(field, in: app)
        XCTAssertGreaterThanOrEqual(field.frame.height, 44)
        XCTAssertEqual(field.placeholderValue, "Pon tu nombre aquí")
        field.tap()
        field.typeText("Luna")
        XCTAssertEqual(field.value as? String, "Luna")
        field.typeText("\n")

        let forward = app.buttons.matching(identifier: "workshop.forward")
        reveal(forward.element(boundBy: 2), in: app)
        XCTAssertEqual(forward.count, 3)
        XCTAssertEqual(app.buttons.matching(identifier: "workshop.back").count, 2, "Screen 4's bar has no Anterior")
        XCTAssertEqual(forward.element(boundBy: 2).label, "Terminar")
        attachScreenshot(of: app, named: "showcase-bars")
    }

    /// Scrolls the showcase until the element can be tapped.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !element.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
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
