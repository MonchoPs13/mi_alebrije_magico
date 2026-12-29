import XCTest

/// Screen 5 (SPEC-decorator §2.3–§2.6): getting there from Screen 4, the tools and their trays, the
/// "Siguiente →" hint, "← Anterior", and later painting and stickers. Each launch starts from the seeded
/// `gallery` scenario (Xóchitl, five alebrijes).
final class DecoratorTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor
    func testDecoratorFrame() {
        let app = launch(scenario: "gallery")
        let title = app.staticTexts["decorator.title"]
        openDecorator(app)

        step("Screen 5 opens with Pintar active and every tool on screen") {
            XCTAssertEqual(title.label, "¡A decorar!")
            XCTAssertTrue(canvas(in: app).exists)
            for tool in ["paint", "patterns", "shine", "stickers"] {
                XCTAssertTrue(app.buttons["decorator.tool.\(tool)"].isHittable, "\(tool) fits on screen")
            }
            XCTAssertTrue(app.buttons["decorator.tool.paint"].waitForSelection())
            XCTAssertTrue(app.buttons["workshop.back"].exists)
            attachScreenshot(of: app, named: "screen5-paint")
        }

        step("Pintar's tray starts with the first paint picked; tapping another picks it") {
            let first = app.buttons["decorator.item.paint.color_rosa_mexicano"]
            XCTAssertTrue(first.waitForSelection())
            XCTAssertEqual(first.label, "Pintura rosa mexicano")
            let other = app.buttons["decorator.item.paint.color_naranja_cempasuchil"]
            other.tap()
            XCTAssertTrue(other.waitForSelection())
            XCTAssertFalse(first.isSelected)
        }

        step("Nothing to undo or clear yet") {
            XCTAssertFalse(app.buttons["decorator.undo"].isEnabled)
            XCTAssertFalse(app.buttons["decorator.clearAll"].isEnabled)
        }

        step("Each tool shows its own tray") {
            app.buttons["decorator.tool.patterns"].tap()
            XCTAssertTrue(app.buttons["decorator.item.pattern.none"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["decorator.item.pattern.pattern_puntos"].waitForSelection())
            attachScreenshot(of: app, named: "screen5-patterns")
            app.buttons["decorator.tool.shine"].tap()
            XCTAssertTrue(app.buttons["decorator.item.shine.gold"].waitForSelection())
            attachScreenshot(of: app, named: "screen5-shine")
            app.buttons["decorator.tool.stickers"].tap()
            XCTAssertTrue(app.buttons["decorator.item.sticker.sticker_cempasuchil"].waitForExistence(timeout: 10))
            attachScreenshot(of: app, named: "screen5-stickers")
            app.buttons["decorator.tool.paint"].tap()
            XCTAssertTrue(
                app.buttons["decorator.item.paint.color_naranja_cempasuchil"].waitForSelection(),
                "Pintar kept its pick")
        }

        step("With nothing decorated, Siguiente first shows the hint, then goes on") {
            app.buttons["workshop.forward"].tap()
            let hint = app.staticTexts["decorator.hint"]
            XCTAssertTrue(hint.waitForExistence(timeout: 10))
            XCTAssertEqual(hint.label, "¡Dale color a tu alebrije!")
            XCTAssertTrue(title.exists, "Still on Screen 5")
            attachScreenshot(of: app, named: "screen5-hint")
            app.buttons["workshop.forward"].tap()
            XCTAssertTrue(app.staticTexts["comingSoon.title"].waitForExistence(timeout: 10))
        }

        step("← Anterior goes back to Screen 4") {
            app.buttons["topBar.gallery"].tap()
            openDecorator(app)
            app.buttons["workshop.back"].tap()
            XCTAssertTrue(app.staticTexts["builder.title"].waitForExistence(timeout: 10))
        }
    }

    // MARK: - Helpers

    /// From the gallery (or after the profile picker): "+ Crear Alebrije", then "Siguiente →" on Screen 4.
    @MainActor
    private func openDecorator(_ app: XCUIApplication) {
        let create = app.buttons["gallery.create"]
        if !create.waitForExistence(timeout: 5) {
            let bubble = app.buttons["profile.bubble.0"]
            XCTAssertTrue(bubble.waitForExistence(timeout: 30))
            bubble.tap()
        }
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        create.tap()
        XCTAssertTrue(app.staticTexts["builder.title"].waitForExistence(timeout: 15))
        app.buttons["workshop.forward"].tap()
        XCTAssertTrue(app.staticTexts["decorator.title"].waitForExistence(timeout: 15))
    }

    /// The Screen 5 canvas, found by its VoiceOver label ("Alebrije: cabeza …").
    @MainActor
    private func canvas(in app: XCUIApplication) -> XCUIElement {
        app.images.matching(NSPredicate(format: "label BEGINSWITH %@", "Alebrije: ")).firstMatch
    }

    @MainActor
    private func launch(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestScenario", scenario]
        app.launch()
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
    private func step(_ name: String, _ body: () -> Void) {
        XCTContext.runActivity(named: name) { _ in body() }
    }
}

extension XCUIElement {
    /// Waits until the element reads as selected.
    @MainActor
    fileprivate func waitForSelection(timeout: TimeInterval = 15) -> Bool {
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        return XCTWaiter().wait(for: [selected], timeout: timeout) == .completed
    }
}
