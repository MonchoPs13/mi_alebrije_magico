import XCTest

/// Screen 4 and the workshop frame (SPEC-builder §2.2, §2.3): opening the workshop from the gallery, the ways out
/// of it, "Siguiente →", the carousel and the categories. Each launch starts from the seeded `gallery` scenario (Xóchitl, five alebrijes).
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

    @MainActor
    func testSwapParts() {
        let app = launch(scenario: "gallery")
        let bubble = app.buttons["profile.bubble.0"]
        XCTAssertTrue(bubble.waitForExistence(timeout: 30))
        bubble.tap()
        let create = app.buttons["gallery.create"]
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        create.tap()
        let title = app.staticTexts["builder.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 15))

        step("Cabeza is active; tapping the other head swaps it in") {
            XCTAssertTrue(app.buttons["builder.category.head"].waitForSelection())
            XCTAssertTrue(app.buttons["builder.option.head_jaguar"].waitForSelection(), "The draft's head is selected")
            XCTAssertFalse(app.buttons["builder.nextPage"].isEnabled, "Two heads fit in one page")
            let xolo = app.buttons["builder.option.head_xolo"]
            xolo.tap()
            XCTAssertTrue(xolo.waitForSelection())
            XCTAssertTrue(preview(in: app).waitForLabel(containing: "cabeza Xolo"), preview(in: app).label)
            attachScreenshot(of: app, named: "screen4-head")
        }

        step("Cuerpo swaps the body") {
            app.buttons["builder.category.body"].tap()
            XCTAssertTrue(app.buttons["builder.category.body"].waitForSelection())
            let ave = app.buttons["builder.option.body_ave"]
            XCTAssertTrue(ave.waitForExistence(timeout: 10))
            ave.tap()
            XCTAssertTrue(preview(in: app).waitForLabel(containing: "cuerpo Ave"), preview(in: app).label)
            attachScreenshot(of: app, named: "screen4-body")
        }

        step("Alas ends with Sin alas") {
            app.buttons["builder.category.wings"].tap()
            let none = app.buttons["builder.option.none"]
            XCTAssertTrue(none.waitForExistence(timeout: 10))
            XCTAssertEqual(none.label, "Sin alas")
            none.tap()
            XCTAssertTrue(none.waitForSelection())
            XCTAssertTrue(preview(in: app).waitForLabel(containing: "sin alas"), preview(in: app).label)
            attachScreenshot(of: app, named: "screen4-wings")
        }

        step("Cola shows the tails") {
            app.buttons["builder.category.tail"].tap()
            XCTAssertTrue(app.buttons["builder.option.tail_dragon"].waitForSelection())
            attachScreenshot(of: app, named: "screen4-tail")
        }

        step("Sorpresa changes the creature") {
            let before = preview(in: app).label
            app.buttons["builder.surprise"].tap()
            let changed = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "label != %@", before), object: preview(in: app))
            XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 15), .completed, "Still \(before)")
            attachScreenshot(of: app, named: "screen4-surprise")
        }

        step("🏠 Galería after a change asks first; Seguir creando stays") {
            app.buttons["topBar.gallery"].tap()
            let alert = app.alerts.firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 10))
            XCTAssertEqual(alert.label, "¿Salir sin guardar? Tu alebrije se perderá")
            attachScreenshot(of: app, named: "screen4-exit-alert")
            alert.buttons["Seguir creando"].tap()
            XCTAssertTrue(title.waitForExistence(timeout: 10))
            XCTAssertTrue(title.exists, "Still on Screen 4 with the changes")
        }

        step("Sí, salir goes back to the gallery") {
            app.buttons["topBar.gallery"].tap()
            let alert = app.alerts.firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 10))
            alert.buttons["Sí, salir"].tap()
            XCTAssertTrue(create.waitForExistence(timeout: 10))
        }

        step("The next + Crear Alebrije starts fresh") {
            create.tap()
            XCTAssertTrue(title.waitForExistence(timeout: 15))
            XCTAssertTrue(preview(in: app).waitForLabel(containing: "cabeza Jaguar"), preview(in: app).label)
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

extension XCUIElement {
    /// Waits until the element reads as selected.
    @MainActor
    fileprivate func waitForSelection(timeout: TimeInterval = 15) -> Bool {
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        return XCTWaiter().wait(for: [selected], timeout: timeout) == .completed
    }

    /// Waits until the element's label contains some text.
    @MainActor
    fileprivate func waitForLabel(containing text: String, timeout: TimeInterval = 15) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
