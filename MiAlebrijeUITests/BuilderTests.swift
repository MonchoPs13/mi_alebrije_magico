import XCTest

/// Screen 4 and the workshop frame (SPEC-builder §2.2, §2.3): opening the workshop from the gallery, the ways out
/// of it, and "Siguiente →". Each launch starts from the seeded `gallery` scenario (Xóchitl, five alebrijes).
final class BuilderTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor
    func testWorkshopFrame() {
        let app = launch(scenario: "gallery")
        let bubble = app.buttons["profile.bubble.0"]
        XCTAssertTrue(bubble.waitForExistence(timeout: 30))
        bubble.tap()
        let create = app.buttons["gallery.create"]
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        let title = app.staticTexts["builder.title"]

        step("+ Crear Alebrije opens Screen 4 with a complete creature") {
            create.tap()
            XCTAssertTrue(title.waitForExistence(timeout: 15))
            XCTAssertEqual(title.label, "¡Arma tu Alebrije!")
            XCTAssertTrue(preview(in: app).waitForExistence(timeout: 10))
            XCTAssertEqual(
                preview(in: app).label, "Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón",
                "A new draft has the default parts")
            XCTAssertTrue(app.buttons["topBar.gallery"].exists)
            XCTAssertFalse(app.buttons["workshop.back"].exists, "No Anterior on the first step")
            attachScreenshot(of: app, named: "screen4-new")
        }

        step("A swipe from the left edge doesn't leave the workshop") {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
            start.press(forDuration: 0.1, thenDragTo: end)
            sleep(1)
            XCTAssertTrue(title.exists, "Still on Screen 4")
            let galleryButton = app.buttons["gallery.create"]
            XCTAssertFalse(galleryButton.exists && galleryButton.isHittable, "The gallery isn't showing")
        }

        step("Siguiente → opens Screen 5 (a placeholder for now)") {
            app.buttons["workshop.forward"].tap()
            XCTAssertTrue(app.staticTexts["comingSoon.title"].waitForExistence(timeout: 10))
            app.buttons["topBar.gallery"].tap()
            XCTAssertTrue(create.waitForExistence(timeout: 10))
        }

        step("🏠 Galería with nothing unsaved leaves at once") {
            create.tap()
            XCTAssertTrue(title.waitForExistence(timeout: 15))
            app.buttons["topBar.gallery"].tap()
            XCTAssertTrue(create.waitForExistence(timeout: 10))
            XCTAssertFalse(app.alerts.firstMatch.exists, "Nothing to lose, so no question")
        }
    }

    // MARK: - Helpers

    /// The Screen 4 preview, found by its VoiceOver label ("Alebrije: cabeza …").
    @MainActor
    private func preview(in app: XCUIApplication) -> XCUIElement {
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
