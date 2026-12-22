import AlebrijeCore
import Foundation
import Testing
import UIKit

@testable import MiAlebrije

/// Proves the test target runs inside the app and can see its resources and the core package.
@Suite("App skeleton")
@MainActor
struct SmokeTests {
    @Test("The core package is linked")
    func coreIsLinked() {
        #expect(ColorToken.allCases.count == 15, "12 design colors and 3 shine colors")
    }

    @Test("The launch-screen color exists in the asset catalog")
    func launchColorExists() {
        #expect(UIColor(named: ColorToken.bgNight.rawValue) != nil)
    }

    @Test("Strings come from the String Catalog in Spanish")
    func stringsAreSpanish() {
        #expect(String(localized: "nav.gallery") == "Galería")
        #expect(String(localized: "app.name") == "Mi Alebrije Mágico")
    }

    @Test("The app declares no permission usage descriptions (SPEC.md §9)")
    func noPermissions() {
        let keys = Bundle.main.infoDictionary?.keys.map { $0 } ?? []
        #expect(!keys.contains { $0.hasPrefix("NS") && $0.hasSuffix("UsageDescription") })
    }

    @Test("Portrait only, on iPhone and iPad (PDF §2)")
    func portraitOnly() throws {
        // Read the file itself: on an iPhone, `Bundle.main.infoDictionary` leaves out the `~ipad` keys.
        let url = try #require(Bundle.main.url(forResource: "Info", withExtension: "plist"))
        let info = try #require(
            PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
        #expect(info["UISupportedInterfaceOrientations"] as? [String] == ["UIInterfaceOrientationPortrait"])
        #expect(info["UISupportedInterfaceOrientations~ipad"] as? [String] == ["UIInterfaceOrientationPortrait"])
    }
}
