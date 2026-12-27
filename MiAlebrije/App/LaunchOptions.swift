import Foundation

/// How the app was asked to start. These options exist only in Debug builds, for developers and UI tests; a
/// release build always starts normally.
///
/// They are launch arguments, which `UserDefaults` reads:
/// - `-DeveloperHome YES` opens the developer home (design showcase and rendering lab) instead of Screen 1.
/// - `-UITestScenario gallery` starts on an in-memory store seeded with a named ``TestScenario``.
/// - `-UITestHoldLoading YES` keeps Screen 1 up, for its screenshot.
/// - `-UITestStoreFailures 1` makes opening the store fail that many times, to show "¡Ups! Algo salió mal".
struct LaunchOptions {
    /// Whether to open the developer home.
    var developerHome = false

    #if DEBUG
        /// The seeded store to start with, if any.
        var scenario: TestScenario?
        /// Whether Screen 1 stays up instead of finishing.
        var holdsLoading = false
        /// How many times opening the store fails before it works.
        var storeFailures = 0
    #endif

    /// Reads the options.
    /// - Parameter defaults: Where launch arguments land.
    /// - Returns: The options; all off in release builds.
    static func current(_ defaults: UserDefaults = .standard) -> LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
            options.developerHome = defaults.bool(forKey: "DeveloperHome")
            options.scenario = defaults.string(forKey: "UITestScenario").flatMap(TestScenario.init(rawValue:))
            options.holdsLoading = defaults.bool(forKey: "UITestHoldLoading")
            options.storeFailures = defaults.integer(forKey: "UITestStoreFailures")
        #endif
        return options
    }
}
