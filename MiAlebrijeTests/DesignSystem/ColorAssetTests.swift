import AlebrijeCore
import Testing
import UIKit

@testable import MiAlebrije

/// The generated color sets match the tested values in ``ColorToken`` (ADR 0009).
@Suite("Color assets")
@MainActor
struct ColorAssetTests {
    @Test("Every color token is in the asset catalog with its hex value", arguments: ColorToken.allCases)
    func tokenMatchesAsset(_ token: ColorToken) throws {
        let color = try #require(UIColor(named: token.rawValue))
        try assertMatches(color, token.rgba)
    }

    @Test("The accent color is marigold")
    func accentIsMarigold() throws {
        let color = try #require(UIColor(named: "AccentColor"))
        try assertMatches(color, ColorToken.marigold.rgba)
    }

    /// Compares components within 1/255, the precision of an 8-bit color set.
    private func assertMatches(_ color: UIColor, _ expected: RGBA) throws {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        try #require(color.getRed(&red, green: &green, blue: &blue, alpha: &alpha))
        let tolerance = 1.0 / 255
        #expect(abs(Double(red) - expected.red) <= tolerance)
        #expect(abs(Double(green) - expected.green) <= tolerance)
        #expect(abs(Double(blue) - expected.blue) <= tolerance)
        #expect(abs(Double(alpha) - expected.alpha) <= tolerance)
    }
}
