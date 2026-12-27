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

        step("A guest sees the banner and the empty gallery") {
            XCTAssertTrue(app.staticTexts["guest.banner"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.staticTexts["gallery.empty"].exists)
            attachScreenshot(of: app, named: "screen3-guest-empty")
        }

        step("Crear perfil opens the form as a sheet") {
            app.buttons["guest.createProfile"].tap()
            let close = app.buttons["profile.close"]
            XCTAssertTrue(close.waitForExistence(timeout: 10))
            XCTAssertFalse(app.buttons["profile.guest"].exists, "The sheet has Cerrar instead of the guest link")
            close.tap()
            XCTAssertTrue(app.staticTexts["guest.banner"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testGallery() {
        let app = launch(scenario: "gallery")
        let bubble = app.buttons["profile.bubble.0"]
        XCTAssertTrue(bubble.waitForExistence(timeout: 30))
        bubble.tap()
        let first = app.descendants(matching: .any)["gallery.tile.0"].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        XCTAssertEqual(first.label, "Luzbel", "The most recently saved comes first")
        XCTAssertEqual(app.descendants(matching: .any)["gallery.tile.1"].firstMatch.label, "Pancho")
        attachScreenshot(of: app, named: "screen3-gallery")

        step("¿Sabías que? shows a fact") {
            app.buttons["gallery.fact"].tap()
            XCTAssertTrue(app.staticTexts["toast.message"].waitForExistence(timeout: 15))
            attachScreenshot(of: app, named: "screen3-fact")
        }

        step("A tap selects a tile and shows the action bar; X brings the buttons back") {
            first.tap()
            XCTAssertTrue(app.buttons["gallery.play"].waitForExistence(timeout: 15))
            XCTAssertTrue(first.isSelected)
            XCTAssertFalse(app.buttons["gallery.create"].exists)
            attachScreenshot(of: app, named: "screen3-selected")
            app.buttons["gallery.deselect"].tap()
            XCTAssertTrue(app.buttons["gallery.create"].waitForExistence(timeout: 15))
        }

        step("Borrar asks first; No keeps Luzbel") {
            first.tap()
            XCTAssertTrue(app.buttons["gallery.delete"].waitForExistence(timeout: 15))
            app.buttons["gallery.delete"].tap()
            let alert = app.alerts.firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 15))
            XCTAssertEqual(alert.label, "¿Borrar a Luzbel? No se puede deshacer")
            attachScreenshot(of: app, named: "screen3-delete-alert")
            alert.buttons["No"].tap()
            XCTAssertEqual(first.label, "Luzbel")
        }

        step("Sí, borrar removes it") {
            if !app.buttons["gallery.delete"].exists { first.tap() }
            app.buttons["gallery.delete"].tap()
            let alert = app.alerts.firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 15))
            alert.buttons["Sí, borrar"].tap()
            let moved = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "label == %@", "Pancho"), object: first)
            XCTAssertEqual(XCTWaiter.wait(for: [moved], timeout: 15), .completed, "Pancho is first now")
            XCTAssertTrue(app.buttons["gallery.create"].exists, "The selection went with it")
        }

        step("¡A Jugar! opens its placeholder") {
            first.tap()
            app.buttons["gallery.play"].tap()
            XCTAssertTrue(app.staticTexts["comingSoon.title"].waitForExistence(timeout: 15))
        }
    }

    @MainActor
    func testHundred() {
        let app = launch(scenario: "hundred")
        let bubble = app.buttons["profile.bubble.0"]
        XCTAssertTrue(bubble.waitForExistence(timeout: 60))
        bubble.tap()
        let grid = app.descendants(matching: .any)["gallery.grid"].firstMatch
        XCTAssertTrue(grid.waitForExistence(timeout: 15))
        let last = app.descendants(matching: .any)["gallery.tile.99"].firstMatch
        var swipes = 0
        while !last.exists && swipes < 40 {
            grid.swipeUp(velocity: .fast)
            swipes += 1
        }
        XCTAssertTrue(last.waitForExistence(timeout: 10), "Scrolled to the end in \(swipes) swipes")
        XCTAssertEqual(last.label, "Alebrije 100")
        attachScreenshot(of: app, named: "screen3-hundred-end")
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
                XCTWaiter.wait(for: [typed], timeout: 20), .completed, "The field shows \(field.value ?? "")")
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
