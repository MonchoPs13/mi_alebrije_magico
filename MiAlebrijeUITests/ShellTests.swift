import XCTest

/// The app's front door: loading leads to the right state of Screen 2, a profile or a guest reaches the gallery,
/// "Salir" comes back, and buttons for screens not built yet lead to a placeholder (SPEC-profiles-gallery §2.1,
/// §2.6). Each launch starts from a seeded in-memory store (`-UITestScenario`).
final class ShellTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor
    func testNoProfiles() {
        let app = launch(scenario: "empty")
        let title = app.staticTexts["profile.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Loading leads to Screen 2")
        XCTAssertEqual(title.label, "¡Crea tu perfil!", "With no profiles, State A")

        step("A guest reaches the gallery in one tap") {
            app.buttons["profile.guest"].tap()
            let hello = app.staticTexts["gallery.hello"]
            XCTAssertTrue(hello.waitForExistence(timeout: 10))
            XCTAssertEqual(hello.label, "¡Hola, invitado!")
        }
    }

    @MainActor
    func testCreateProfile() {
        let app = launch(scenario: "empty")
        XCTAssertTrue(app.staticTexts["profile.title"].waitForExistence(timeout: 30))
        let chosen = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'profile.avatar.'"))
            .matching(NSPredicate(format: "isSelected == true"))
        XCTAssertEqual(chosen.count, 1, "One avatar is preselected")
        attachScreenshot(of: app, named: "screen2-create")

        step("¡A crear! with no name asks for one") {
            app.buttons["profile.create"].tap()
            let message = app.staticTexts["profile.message"]
            XCTAssertTrue(message.waitForExistence(timeout: 15))
            XCTAssertEqual(message.label, "¡Escribe tu nombre!")
            attachScreenshot(of: app, named: "screen2-empty-name")
        }

        step("Luna with the second avatar reaches her empty gallery") {
            app.buttons["profile.avatar.1"].tap()
            XCTAssertTrue(app.buttons["profile.avatar.1"].waitForSelection())
            let field = app.textFields["profile.name"]
            field.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 15))
            field.typeText("Luna")
            let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "Luna"), object: field)
            XCTAssertEqual(
                XCTWaiter.wait(for: [typed], timeout: 10), .completed, "The field shows \(field.value ?? "")")
            app.buttons["profile.create"].tap()
            let hello = app.staticTexts["gallery.hello"]
            XCTAssertTrue(hello.waitForExistence(timeout: 20))
            XCTAssertEqual(hello.label, "¡Hola, Luna!")
        }
    }

    @MainActor
    func testOneProfile() {
        let app = launch(scenario: "oneProfile")
        let title = app.staticTexts["profile.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Loading leads to Screen 2, never into the profile")
        XCTAssertEqual(title.label, "¿Quién juega?", "With profiles, State B")
        attachScreenshot(of: app, named: "screen2-pick")

        step("Papás opens the parental sheet") {
            app.buttons["profile.parents"].tap()
            XCTAssertTrue(app.staticTexts["comingSoon.title"].waitForExistence(timeout: 10))
            app.buttons["comingSoon.close"].tap()
            XCTAssertTrue(app.buttons["profile.new"].waitForExistence(timeout: 10))
        }

        step("+ Nuevo perfil opens the form, and ← Atrás comes back") {
            app.buttons["profile.new"].tap()
            let back = app.buttons["profile.back"]
            XCTAssertTrue(back.waitForExistence(timeout: 10))
            XCTAssertEqual(app.staticTexts["profile.title"].label, "¡Crea tu perfil!")
            back.tap()
            XCTAssertTrue(app.buttons["profile.bubble.0"].waitForExistence(timeout: 10))
        }

        step("A bubble opens that profile's gallery") {
            let bubble = app.buttons["profile.bubble.0"]
            XCTAssertEqual(bubble.label, "Xóchitl")
            bubble.tap()
            let hello = app.staticTexts["gallery.hello"]
            XCTAssertTrue(hello.waitForExistence(timeout: 10))
            XCTAssertEqual(hello.label, "¡Hola, Xóchitl!")
        }

        step("Buttons for screens not built yet lead to a placeholder and back") {
            app.buttons["gallery.photos"].tap()
            XCTAssertTrue(app.staticTexts["comingSoon.title"].waitForExistence(timeout: 10))
            app.buttons["topBar.gallery"].tap()
            XCTAssertTrue(app.buttons["gallery.create"].waitForExistence(timeout: 10))
        }

        step("Salir goes back to ¿Quién juega?") {
            app.buttons["gallery.exit"].tap()
            let pick = app.staticTexts["profile.title"]
            XCTAssertTrue(pick.waitForExistence(timeout: 10))
            XCTAssertEqual(pick.label, "¿Quién juega?")
        }
    }

    @MainActor
    func testSixProfiles() {
        let app = launch(scenario: "sixProfiles")
        XCTAssertTrue(app.buttons["profile.bubble.0"].waitForExistence(timeout: 30))
        attachScreenshot(of: app, named: "screen2-six")
        // The grid is lazy; on iPhone the last row starts below the screen.
        app.swipeUp()
        XCTAssertTrue(app.buttons["profile.bubble.5"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["profile.new"].exists, "No + Nuevo perfil at 6 profiles")
    }

    @MainActor
    func testLoadingScreen() {
        let app = launch(scenario: "empty", ["-UITestHoldLoading", "YES"])
        XCTAssertTrue(app.staticTexts["loading.title"].waitForExistence(timeout: 30))
        let bar = app.descendants(matching: .any)["loading.bar"]
        XCTAssertTrue(bar.waitForExistence(timeout: 10))
        XCTAssertEqual(bar.label, "Cargando")
        XCTAssertTrue(app.descendants(matching: .any)["loading.fact"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "screen1-loading")
    }

    @MainActor
    func testStoreFailure() {
        let app = launch(scenario: "empty", ["-UITestStoreFailures", "1"])
        let message = app.staticTexts["store.failed"]
        XCTAssertTrue(message.waitForExistence(timeout: 30))
        XCTAssertEqual(message.label, "¡Ups! Algo salió mal")
        attachScreenshot(of: app, named: "screen1-store-failed")
        app.buttons["store.retry"].tap()
        let title = app.staticTexts["profile.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Reintentar opens the store and goes on")
        XCTAssertEqual(title.label, "¡Crea tu perfil!")
    }

    // MARK: - Helpers

    @MainActor
    private func launch(scenario: String, _ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestScenario", scenario] + arguments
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
