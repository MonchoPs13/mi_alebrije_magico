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
    func testOneProfile() {
        let app = launch(scenario: "oneProfile")
        let title = app.staticTexts["profile.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Loading leads to Screen 2, never into the profile")
        XCTAssertEqual(title.label, "¿Quién juega?", "With profiles, State B")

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

    // MARK: - Helpers

    @MainActor
    private func launch(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestScenario", scenario]
        app.launch()
        return app
    }

    @MainActor
    private func step(_ name: String, _ body: () -> Void) {
        XCTContext.runActivity(named: name) { _ in body() }
    }
}
