import XCTest

/// The app launches into the developer home and opens the design-system showcase, stays in portrait, and its components meet the PDF's
/// touch-target, selection, message and navigation rules (PDF §3, §5, §11).
///
/// Launching the app is the slowest part of a UI test on the cloud Mac, so the checks share launches: one
/// walk down the showcase at the default text size, and one launch at the largest text size. Each step is an
/// activity, so the test report says which step failed. That no permission prompt can appear is checked by
/// `SmokeTests.noPermissions`: without usage-description keys, iOS can't show one.
final class LaunchTests: XCTestCase {
    override func setUp() {
        // Keep going after a failed check, so one cloud run reports every problem.
        continueAfterFailure = true
    }

    @MainActor
    func testShowcase() {
        let app = launch()

        step("The app opens on the showcase title") {
            XCTAssertEqual(app.staticTexts["showcase.title"].label, "Mi Alebrije Mágico")
            attachScreenshot(of: app, named: "showcase")
        }

        step("Buttons meet the touch targets and read their words") {
            let next = app.buttons["showcase.next"]
            XCTAssertEqual(next.label, "Siguiente", "VoiceOver reads the words, not the arrow")
            XCTAssertGreaterThanOrEqual(next.frame.height, 64, "PDF §3: primary buttons are at least 64 pt tall")
            if app.windows.firstMatch.frame.width > 700 {
                XCTAssertLessThanOrEqual(next.frame.width, 600, "PDF §2: on iPad, content stays in a 600 pt column")
                attachScreenshot(of: app, named: "showcase-ipad")
            }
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

        step("«¡Guardar!» shows a toast that goes away by itself") {
            let message = app.staticTexts["toast.message"]
            guard tap(app.buttons["showcase.save"], until: message) else { return }
            XCTAssertEqual(message.label, "¡Guardado!")
            XCTAssertTrue(message.waitForNonExistence(timeout: 45), "PDF §5: it disappears by itself (×8 in tests)")
        }

        step("The selected category is marked by more than color") {
            let head = app.buttons["showcase.category.head"]
            let wings = app.buttons["showcase.category.wings"]
            guard reveal(wings, in: app) else { return }
            XCTAssertTrue(head.isSelected)
            XCTAssertFalse(wings.isSelected)
            wings.tap()
            XCTAssertTrue(wings.waitForSelection())
            XCTAssertFalse(head.isSelected)
            attachScreenshot(of: app, named: "showcase-wings-selected")
        }

        // Tapping the toast's button is left to ToastCenterTests, which control time exactly.
        step("The camera's toast has a button") {
            let camera = app.buttons["showcase.camera"]
            guard reveal(camera, in: app) else { return }
            let action = app.buttons["toast.action"]
            guard tap(camera, until: action) else { return }
            XCTAssertEqual(action.label, "Ver Mis fotos")
            attachScreenshot(of: app, named: "toast-photo-saved")
            XCTAssertTrue(app.staticTexts["toast.message"].waitForNonExistence(timeout: 45))
        }

        step("Layout and motion") {
            let shake = app.buttons["showcase.shake"]
            guard reveal(shake, in: app) else { return }
            shake.tap()
            XCTAssertTrue(shake.exists, "Shaking moves the view but leaves it in place")
            attachScreenshot(of: app, named: "showcase-layout-and-motion")
        }

        step("Bars, avatars and the name field") {
            let gallery = app.buttons.matching(identifier: "topBar.gallery").firstMatch
            guard reveal(gallery, in: app) else { return }
            XCTAssertEqual(gallery.label, "Galería", "VoiceOver reads the word, not the house")
            XCTAssertGreaterThanOrEqual(gallery.frame.height, 56, "PDF §3: secondary buttons are at least 56 pt")
            let profiles = app.descendants(matching: .any).matching(identifier: "topBar.profile")
            XCTAssertEqual(profiles.element(boundBy: 0).label, "Xóchitl")
            XCTAssertEqual(profiles.element(boundBy: 1).label, "Invitado")

            let field = app.textFields["showcase.name"]
            guard reveal(field, in: app) else { return }
            XCTAssertEqual(field.placeholderValue, "Pon tu nombre aquí")
            // The text line is about 26 pt tall; the 64 pt pill around it is the touch target (PDF §3: ≥ 44 pt).
            // Tap 6 pt inside the pill's top edge, well above the text line.
            let pillEdge = field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .withOffset(CGVector(dx: 0, dy: -(Self.pillHeight / 2 - 6)))
            pillEdge.tap()
            if !field.waitForKeyboardFocus() {
                XCTFail("A tap on the pill's edge didn't start typing")
                field.tap()
            }
            // Typing while the keyboard is still sliding in drops keys on the slow cloud Mac ("L" for "Luna").
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
            field.typeText("Luna")
            let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "Luna"), object: field)
            XCTAssertEqual(XCTWaiter.wait(for: [typed], timeout: 5), .completed, "The field shows \(field.value ?? "")")
            field.typeText("\n")

            let forward = app.buttons.matching(identifier: "workshop.forward")
            guard reveal(forward.element(boundBy: 2), in: app) else { return }
            XCTAssertEqual(forward.count, 3)
            XCTAssertEqual(app.buttons.matching(identifier: "workshop.back").count, 2, "Screen 4's bar has no Anterior")
            XCTAssertEqual(forward.element(boundBy: 2).label, "Terminar")
            attachScreenshot(of: app, named: "showcase-bars")
        }

        step("Colors and fonts") {
            let status = app.staticTexts["showcase.fontStatus"]
            guard reveal(status, in: app) else { return }
            XCTAssertEqual(status.label, "Baloo 2 is loaded")
            attachScreenshot(of: app, named: "showcase-fonts")
            app.swipeDown()
            attachScreenshot(of: app, named: "showcase-colors")
        }

        step("It stays in portrait when the device turns") {
            XCUIDevice.shared.orientation = .landscapeLeft
            defer { XCUIDevice.shared.orientation = .portrait }
            // Nothing should happen, so there is no event to wait for: leave time for a rotation to finish.
            Thread.sleep(forTimeInterval: 2)
            let frame = app.windows.firstMatch.frame
            XCTAssertGreaterThan(frame.height, frame.width)
        }
    }

    @MainActor
    func testMessagesAtLargestTextSize() {
        // Accessibility Medium is the largest size the app allows (PDF §11).
        let app = launch(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        let fact = app.descendants(matching: .any)["showcase.fact"]
        guard reveal(fact, in: app) else { return }
        XCTAssertTrue(fact.label.contains("1936"), "VoiceOver reads the whole fact with its title")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(fact.frame.maxX, window.maxX, "The card fits the width and wraps instead")
        XCTAssertGreaterThan(fact.frame.height, 150, "The card grows with the text")
        let tip = app.staticTexts["showcase.ghostTip"]
        XCTAssertEqual(tip.label, "¡Dale color a tu alebrije!")
        attachScreenshot(of: app, named: "messages-accessibility-medium")
    }

    // MARK: - Helpers

    /// Launches the app and opens the showcase from the developer home. Toasts last 8× longer
    /// (`MiAlebrijeApp.toastSleep`): on the cloud Mac a single UI query takes 4 to 10 s, and a 12 s toast was
    /// sometimes gone before a check saw it.
    @MainActor
    private func launch(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-DeveloperHome", "YES", "-UITestToastScale", "8"] + arguments
        app.launch()
        let showcase = app.buttons["home.showcase"]
        XCTAssertTrue(showcase.waitForExistence(timeout: 30), "The app opens on the developer home")
        showcase.tap()
        XCTAssertTrue(app.staticTexts["showcase.title"].waitForExistence(timeout: 10))
        return app
    }

    /// Runs one named step of a longer test; the report lists failures under the step's name.
    @MainActor
    private func step(_ name: String, _ body: () -> Void) {
        XCTContext.runActivity(named: name) { _ in body() }
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    /// `Metrics.textFieldHeight`; the UI test target can't import the app's code.
    private static let pillHeight: CGFloat = 64

    /// Taps a button and waits for what it shows. On the cloud Mac a tap is sometimes lost while the app is busy,
    /// so a second tap is allowed (noted in the report); the button's own logic is covered by unit tests.
    /// - Parameters:
    ///   - button: The button to tap.
    ///   - shown: The element the tap should show.
    /// - Returns: Whether `shown` appeared; a failure is recorded when it didn't.
    @MainActor
    private func tap(_ button: XCUIElement, until shown: XCUIElement) -> Bool {
        button.tap()
        if shown.waitForExistence(timeout: 15) { return true }
        XCTContext.runActivity(named: "The tap seems lost; tapping again") { _ in button.tap() }
        if shown.waitForExistence(timeout: 15) { return true }
        XCTFail("\(button) didn't show \(shown)")
        return false
    }

    /// Scrolls the showcase down in short drags until the element's top and middle are on screen, clear of the
    /// toast area. Tall elements (the fact card at large text) count once their top half shows. Items at the very
    /// end of the page can't scroll that high: they count once a drag no longer moves them and they're inside the
    /// window. `isHittable` isn't used: it stayed false for some on-screen SwiftUI buttons on iOS 26.
    /// - Returns: Whether the element was reached; a step stops early when it wasn't, instead of failing slowly.
    @MainActor
    @discardableResult
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch
        let visible = window.frame.insetBy(dx: 0, dy: 80)
        var previous: CGRect?
        for _ in 0..<30 {
            if element.exists {
                let frame = element.frame
                if frame.minY >= visible.minY, frame.midY <= visible.maxY {
                    return true
                }
                if frame == previous, window.frame.contains(frame) {
                    return true  // the end of the page
                }
                previous = frame
            }
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            // Hold still before lifting, so the page doesn't coast: a tap on a coasting scroll view only stops it
            // and never reaches the button (the iPad camera toast failures of 2026-12-22).
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.3)
        }
        XCTFail("Couldn't scroll to \(element)")
        return false
    }
}

extension XCUIElement {
    /// Waits until the element reports the selected trait, which VoiceOver reads as "seleccionado".
    @MainActor
    fileprivate func waitForSelection(timeout: TimeInterval = 15) -> Bool {
        let selected = NSPredicate(format: "isSelected == true")
        let expectation = XCTNSPredicateExpectation(predicate: selected, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// Waits until the element is the one receiving typed text.
    @MainActor
    fileprivate func waitForKeyboardFocus(timeout: TimeInterval = 15) -> Bool {
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        let expectation = XCTNSPredicateExpectation(predicate: focused, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
