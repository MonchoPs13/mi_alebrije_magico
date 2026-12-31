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
            let canvas = canvas(in: app)
            XCTAssertTrue(canvas.exists)
            XCTAssertTrue(canvas.label.hasPrefix("Alebrije: "), canvas.label)
            XCTAssertEqual(canvas.value as? String, "Sin decorar")
            XCTAssertEqual(
                app.images.matching(NSPredicate(format: "label BEGINSWITH %@", "Alebrije: ")).count, 1,
                "VoiceOver reads the creature once")
            XCTAssertEqual(canvas.frame.width, canvas.frame.height, accuracy: 1, "The canvas is the square artboard")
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

    @MainActor
    func testPainting() {
        let app = launch(scenario: "gallery")
        openDecorator(app)
        let canvas = canvas(in: app)
        let undo = app.buttons["decorator.undo"]
        let clearAll = app.buttons["decorator.clearAll"]

        step("The canvas starts undecorated") {
            XCTAssertEqual(canvas.value as? String, "Sin decorar")
        }

        step("Pintar: a tap on the belly paints it; Deshacer takes it back") {
            tap(canvas, at: Self.belly)
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"))
            XCTAssertTrue(undo.isEnabled)
            XCTAssertTrue(clearAll.isEnabled)
            attachScreenshot(of: app, named: "screen5-painted")
            undo.tap()
            XCTAssertTrue(canvas.waitForValue("Sin decorar"))
            XCTAssertFalse(undo.isEnabled)
        }

        step("Empty space does nothing") {
            tap(canvas, at: Self.emptySpace)
            XCTAssertFalse(undo.isEnabled)
            XCTAssertEqual(canvas.value as? String, "Sin decorar")
        }

        step("Patrones and Brillo decorate regions too") {
            app.buttons["decorator.tool.patterns"].tap()
            tap(canvas, at: Self.belly)
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"))
            app.buttons["decorator.tool.shine"].tap()
            tap(canvas, at: Self.bodyBase)
            XCTAssertTrue(canvas.waitForValue("2 partes decoradas"))
            app.buttons["decorator.tool.paint"].tap()
            app.buttons["decorator.item.paint.color_turquesa"].tap()
            tap(canvas, at: Self.bodyBase)
            attachScreenshot(of: app, named: "screen5-decorated")
        }

        step("With Flores active, a tap on the canvas does nothing") {
            app.buttons["decorator.tool.stickers"].tap()
            undo.tap()
            XCTAssertTrue(canvas.waitForValue("2 partes decoradas"), "The turquoise is undone; the shine stays")
            tap(canvas, at: Self.belly)
            undo.tap()
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"), "Deshacer took the shine, not a flower tap")
        }

        step("Borrar todo asks; No keeps everything, Sí, borrar clears it, Deshacer brings it back") {
            clearAll.tap()
            let alert = app.alerts.firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 10))
            XCTAssertTrue(alert.staticTexts["¿Borrar toda la decoración?"].exists)
            attachScreenshot(of: app, named: "screen5-clear")
            alert.buttons["No"].tap()
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"))
            clearAll.tap()
            XCTAssertTrue(alert.waitForExistence(timeout: 10))
            alert.buttons["Sí, borrar"].tap()
            XCTAssertTrue(canvas.waitForValue("Sin decorar"))
            XCTAssertFalse(clearAll.isEnabled)
            undo.tap()
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"))
        }
    }

    @MainActor
    func testStickers() {
        let app = launch(scenario: "gallery")
        openDecorator(app)
        let canvas = canvas(in: app)
        let undo = app.buttons["decorator.undo"]
        let placed = app.descendants(matching: .any)["decorator.sticker.0"].firstMatch
        app.buttons["decorator.tool.stickers"].tap()

        step("Tapping a sticker in the tray drops it on the body") {
            app.buttons["decorator.item.sticker.sticker_cempasuchil"].tap()
            XCTAssertTrue(canvas.waitForValue("1 flor"))
            XCTAssertTrue(placed.waitForExistence(timeout: 10))
            XCTAssertEqual(placed.label, "Cempasúchil en el cuerpo")
            XCTAssertTrue(canvas.frame.contains(CGPoint(x: placed.frame.midX, y: placed.frame.midY)))
            attachScreenshot(of: app, named: "screen5-sticker")
        }

        step("Pinching and turning a sticker: each gesture is one undo step") {
            let before = placed.frame
            placed.pinch(withScale: 2, velocity: 1)
            XCTAssertTrue(waitUntil { placed.frame.width > before.width + 4 }, "It grew: \(before) → \(placed.frame)")
            placed.rotate(0.6, withVelocity: 1)
            attachScreenshot(of: app, named: "screen5-sticker-big")
            undo.tap()
            XCTAssertTrue(placed.exists, "The first Deshacer undid the turn only")
            undo.tap()
            XCTAssertTrue(waitUntil { abs(placed.frame.width - before.width) < 2 }, "The second undid the pinch")
            XCTAssertEqual(canvas.value as? String, "1 flor")
        }

        step("Dragging a sticker onto the trash removes it; Deshacer brings it back") {
            let trash = canvas.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: Self.trashCenter, dy: canvas.frame.height - Self.trashCenter))
            placed.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.2, thenDragTo: trash, withVelocity: .slow, thenHoldForDuration: 0.5)
            XCTAssertTrue(canvas.waitForValue("Sin decorar"))
            XCTAssertFalse(placed.exists)
            undo.tap()
            XCTAssertTrue(canvas.waitForValue("1 flor"))
        }

        step("A sticker dragged from the tray lands where it's dropped; off the creature it flies back") {
            let calaverita = app.buttons["decorator.item.sticker.sticker_calaverita"]
                .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            calaverita.press(forDuration: 1, thenDragTo: canvas.coordinate(withNormalizedOffset: Self.belly))
            XCTAssertTrue(canvas.waitForValue("2 flores"))
            calaverita.press(forDuration: 1, thenDragTo: canvas.coordinate(withNormalizedOffset: Self.emptySpace))
            XCTAssertFalse(canvas.waitForValue("3 flores", timeout: 3))
        }
    }

    @MainActor
    func testEditKeepsDecoration() {
        let app = launch(scenario: "gallery")
        let canvas = canvas(in: app)

        step("Editar on Pancho, then Siguiente: Screen 5 shows his painted belly") {
            let bubble = app.buttons["profile.bubble.0"]
            XCTAssertTrue(bubble.waitForExistence(timeout: 30))
            bubble.tap()
            let pancho = app.descendants(matching: .any)["gallery.tile.1"].firstMatch
            XCTAssertTrue(pancho.waitForExistence(timeout: 15))
            XCTAssertEqual(pancho.label, "Pancho")
            pancho.tap()
            app.buttons["gallery.edit"].tap()
            XCTAssertTrue(app.staticTexts["builder.title"].waitForExistence(timeout: 15))
            app.buttons["workshop.forward"].tap()
            XCTAssertTrue(app.staticTexts["decorator.title"].waitForExistence(timeout: 15))
            XCTAssertTrue(canvas.waitForValue("1 parte decorada"))
            attachScreenshot(of: app, named: "screen5-pancho")
        }

        step("← Anterior and back keeps the decoration, a new flower included") {
            // Pancho's body is the Ave, whose belly reaches the felino's base point, so a flower is added instead.
            app.buttons["decorator.tool.stickers"].tap()
            app.buttons["decorator.item.sticker.sticker_cempasuchil"].tap()
            XCTAssertTrue(canvas.waitForValue("1 parte decorada, 1 flor"))
            app.buttons["workshop.back"].tap()
            XCTAssertTrue(app.staticTexts["builder.title"].waitForExistence(timeout: 10))
            app.buttons["workshop.forward"].tap()
            XCTAssertTrue(app.staticTexts["decorator.title"].waitForExistence(timeout: 10))
            XCTAssertTrue(canvas.waitForValue("1 parte decorada, 1 flor"))
        }
    }

    @MainActor
    func testStickerLimit() {
        let app = launch(scenario: "decorated")
        let canvas = canvas(in: app)

        step("Fiesta opens on Screen 5 with 30 flowers and every region decorated") {
            let create = app.buttons["gallery.create"]
            if !create.waitForExistence(timeout: 5) {
                let bubble = app.buttons["profile.bubble.0"]
                XCTAssertTrue(bubble.waitForExistence(timeout: 30))
                bubble.tap()
            }
            let fiesta = app.descendants(matching: .any)["gallery.tile.0"].firstMatch
            XCTAssertTrue(fiesta.waitForExistence(timeout: 15))
            XCTAssertEqual(fiesta.label, "Fiesta")
            fiesta.tap()
            app.buttons["gallery.edit"].tap()
            XCTAssertTrue(app.staticTexts["builder.title"].waitForExistence(timeout: 15))
            app.buttons["workshop.forward"].tap()
            XCTAssertTrue(app.staticTexts["decorator.title"].waitForExistence(timeout: 15))
            XCTAssertTrue(
                waitUntil { (canvas.value as? String)?.hasSuffix(", 30 flores") == true },
                "\(String(describing: canvas.value))")
            XCTAssertTrue(app.descendants(matching: .any)["decorator.sticker.29"].firstMatch.exists)
            attachScreenshot(of: app, named: "screen5-decorated-30")
        }

        step("A 31st flower isn't added; the ghost says so") {
            app.buttons["decorator.tool.stickers"].tap()
            app.buttons["decorator.item.sticker.sticker_calaverita"].tap()
            let hint = app.staticTexts["decorator.hint.stickerLimit"]
            XCTAssertTrue(hint.waitForExistence(timeout: 10))
            XCTAssertEqual(hint.label, "¡Ya no caben más flores!")
            XCTAssertTrue((canvas.value as? String)?.hasSuffix(", 30 flores") == true)
            attachScreenshot(of: app, named: "screen5-stickerLimit")
            XCTAssertTrue(waitUntil(timeout: 8) { !hint.exists }, "It goes away after 3 s")
        }
    }

    // MARK: - Helpers

    /// Points on the default creature's artboard (De pie), as fractions of the canvas. The felino's belly is the
    /// ellipse around (0.47, 0.67) in `scripts/make-placeholder-art.py`; its base is the torso above the belly,
    /// clear of the spots; the top-left corner is empty.
    private static let belly = CGVector(dx: 0.47, dy: 0.67)
    private static let bodyBase = CGVector(dx: 0.40, dy: 0.60)
    private static let emptySpace = CGVector(dx: 0.06, dy: 0.06)
    /// The trash's center from the canvas's bottom-left corner, in points: half of its 56 pt circle.
    private static let trashCenter: CGFloat = 28

    /// Waits until `condition` holds, checking it four times a second.
    @MainActor
    private func waitUntil(timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        return condition()
    }

    @MainActor
    private func tap(_ canvas: XCUIElement, at point: CGVector) {
        canvas.coordinate(withNormalizedOffset: point).tap()
    }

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

    /// The Screen 5 canvas: the overlay that takes taps, exactly the artboard, read as "Alebrije: cabeza …".
    @MainActor
    private func canvas(in app: XCUIApplication) -> XCUIElement {
        app.images["decorator.canvas"].firstMatch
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
    /// Waits until the element's accessibility value is `value`.
    @MainActor
    fileprivate func waitForValue(_ value: String, timeout: TimeInterval = 10) -> Bool {
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: self)
        return XCTWaiter().wait(for: [matches], timeout: timeout) == .completed
    }

    /// Waits until the element reads as selected.
    @MainActor
    fileprivate func waitForSelection(timeout: TimeInterval = 15) -> Bool {
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        return XCTWaiter().wait(for: [selected], timeout: timeout) == .completed
    }
}
