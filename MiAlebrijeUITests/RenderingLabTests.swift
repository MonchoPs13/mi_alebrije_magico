import XCTest

/// The rendering lab: taps find the region under the finger in every pose, parts can be switched, and screenshots
/// of the painted creature in its 3 poses are attached for review (SPEC-rendering §2.8, §5).
///
/// One launch, several named steps, like `LaunchTests`: launching is the slowest part on the cloud Mac.
final class RenderingLabTests: XCTestCase {
    /// The felino's belly in each pose, on the creature's artboard: the De pie point moved by the pose's
    /// `decalTransform` in `catalog.json`. The UI test target can't import the app or the core to compute them.
    private static let belly: [(pose: String, x: CGFloat, y: CGFloat)] = [
        ("standing", 0.47, 0.67),
        ("sitting", 0.4987, 0.6961),
        ("flying", 0.4771, 0.6681),
    ]

    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor
    func testLab() {
        let app = XCUIApplication()
        app.launchArguments += ["-DeveloperHome", "YES"]
        app.launch()
        let lab = app.buttons["home.lab"]
        XCTAssertTrue(lab.waitForExistence(timeout: 30), "The app opens on the developer home")
        lab.tap()
        // The image VoiceOver reads, found by its label: the lab sets no identifier on the alebrije (see the screen).
        let image = app.images.matching(NSPredicate(format: "label BEGINSWITH %@", "Alebrije: ")).firstMatch
        XCTAssertTrue(image.waitForExistence(timeout: 10))
        // Taps go through the touch area, which is exactly the artboard.
        let creature = app.descendants(matching: .any)["lab.touchArea"]
        XCTAssertTrue(creature.waitForExistence(timeout: 10))

        step("VoiceOver reads the design and outlines the drawing, not the parts' moved frames") {
            XCTAssertTrue(image.label.hasPrefix("Alebrije: "), "label: \(image.label)")
            let (outline, drawing) = (image.frame, creature.frame)
            let matches =
                abs(outline.minX - drawing.minX) < 2 && abs(outline.minY - drawing.minY) < 2
                && abs(outline.width - drawing.width) < 2 && abs(outline.height - drawing.height) < 2
            XCTAssertTrue(matches, "outline \(outline), drawing \(drawing)")
            if !matches {
                // Every element with its frame, to see where the outline comes from.
                let tree = XCTAttachment(string: app.debugDescription)
                tree.name = "lab-accessibility-tree"
                tree.lifetime = .keepAlways
                add(tree)
            }
        }
        let caption = app.staticTexts["lab.lastRegion"]

        step("A tap on the belly finds body.belly in every pose") {
            for belly in Self.belly {
                tapChip("lab.pose.\(belly.pose)", in: app)
                tap(creature, x: belly.x, y: belly.y)
                XCTAssertTrue(caption.waitForLabel("body.belly"), "\(belly.pose): read \(caption.label)")
            }
        }

        step("A tap on empty space finds nothing") {
            tapChip("lab.pose.standing", in: app)
            tap(creature, x: 0.03, y: 0.03)
            XCTAssertTrue(caption.waitForLabel("none"), "read \(caption.label)")
        }

        step("Paint, shine and stickers in the 3 poses (screenshots)") {
            tapChip("lab.color.color_turquesa", in: app)
            tap(creature, x: 0.47, y: 0.67)
            tapChip("lab.color.color_rosa_mexicano", in: app)
            tap(creature, x: 0.33, y: 0.55)
            tapChip("lab.color.color_amarillo", in: app)
            tapChip("lab.shine.gold", in: app)
            tap(creature, x: 0.70, y: 0.30)
            tapChip("lab.shine.none", in: app)
            tapChip("lab.pattern.pattern_puntos", in: app)
            tapChip("lab.color.color_morado", in: app)
            tap(creature, x: 0.42, y: 0.25)
            tapChip("lab.stickers", in: app)
            for belly in Self.belly {
                tapChip("lab.pose.\(belly.pose)", in: app)
                attachScreenshot(of: app, named: "lab-\(belly.pose)")
            }
        }

        step("Another head replaces the jaguar") {
            tapChip("lab.head.head_xolo", in: app)
            XCTAssertTrue(image.label.contains("cabeza Xolo"), "VoiceOver reads \(image.label)")
        }

        step("Sin alas removes the wings") {
            tapChip("lab.wings.none", in: app)
            XCTAssertTrue(image.label.contains("sin alas"), "VoiceOver reads \(image.label)")
            tapChip("lab.pose.standing", in: app)
            attachScreenshot(of: app, named: "lab-xolo-sin-alas")
        }
    }

    // MARK: - Helpers

    @MainActor
    private func tap(_ creature: XCUIElement, x: CGFloat, y: CGFloat) {
        creature.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
    }

    /// Scrolls the controls until the chip is between the caption and the bottom of the window, then taps it.
    @MainActor
    private func tapChip(_ identifier: String, in app: XCUIApplication) {
        let chip = app.buttons[identifier]
        guard chip.waitForExistence(timeout: 5) else {
            XCTFail("No chip \(identifier)")
            return
        }
        let window = app.windows.firstMatch.frame
        let top = app.staticTexts["lab.lastRegion"].frame.maxY + 8
        let bottom = window.maxY - 24
        for _ in 0..<12 {
            let frame = chip.frame
            if frame.minY >= top, frame.maxY <= bottom {
                chip.tap()
                return
            }
            let up = frame.maxY > bottom  // the chip is below: move the content up
            let from = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.92 : 0.72))
            let to = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.72 : 0.92))
            // Hold still before lifting so the controls don't coast; a tap on a coasting scroll view is lost.
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.3)
        }
        XCTFail("Couldn't scroll to \(identifier)")
    }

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
}

extension XCUIElement {
    /// Waits until the element's label is `expected`.
    @MainActor
    fileprivate func waitForLabel(_ expected: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label == %@", expected)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
