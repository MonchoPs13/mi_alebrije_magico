# Add a screen

How a feature module adds its screen to the app shell, for example `builder` adding Screen 4.

1. **Decide push or sheet.** Screens 4–8 are pushed on Mi Galería's stack; pickers and the parental gate are sheets ([navigation](../architecture/navigation.md)).
2. **The route or sheet case.** Pushed screens use the core's `Route` (`Packages/AlebrijeCore/Sources/AlebrijeCore/Navigation/Route.swift`); add a case only if the screen is new to the map, with a test in `NavigationTests.swift`. Sheets are `Router.Sheet` cases.
3. **The folder.** `MiAlebrije/Features/<Area>/`: the screen view, and an `@Observable` model when it has logic worth unit-testing. Keep rules that don't need SwiftUI in the core package, tested on Linux.
4. **Replace the placeholder.** In `MiAlebrije/App/RootView.swift`, send your route (in `navigationDestination(for: Route.self)`) or sheet (in `.sheet(item:)`) to your screen instead of `ComingSoonScreen`.
5. **Navigate through the router.** Read `@Environment(Router.self)` and call its intents (`goToGallery()`, `back()`, `play(_:)`…). Screens 4–8 put `TopBar` at the top; its "🏠 Galería" calls `router.goToGallery()` (ask first if there are unsaved changes).
6. **Use the design system.** Lay out with `.contentColumn()` (night background, 600 pt column on iPad), `Metrics` for sizes and spacing, `BigButton` and friends. `make design-check` refuses raw colors, font sizes and numeric padding outside `DesignSystem/`.
7. **Strings.** Every visible text is a key in `Localizable.xcstrings` with a comment ([add a string](add-a-string.md)). Give every control an accessibility identifier for UI tests.
8. **Tests.** Unit tests for the model in `MiAlebrijeTests/Features/…`; a UI test that starts from a seeded store (`-UITestScenario`, see `MiAlebrije/App/Debug/TestScenarios.swift`; add a scenario if none fits) and takes screenshots.
9. **Docs.** The module doc's section for the screen, the acceptance-matrix rows, and the navigation page if the map changed.
