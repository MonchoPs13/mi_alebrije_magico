import CoreText
import Foundation
import Testing
import UIKit

@testable import MiAlebrije

/// The bundled Baloo 2 font loads, and every style has a safe size and a fallback (PDF §3, §11).
@Suite("App fonts")
@MainActor
struct AppFontTests {
    @Test("The font file is bundled and listed in UIAppFonts")
    func fontIsBundled() {
        let fonts = Bundle.main.infoDictionary?["UIAppFonts"] as? [String] ?? []
        #expect(fonts == ["Baloo2-Variable.ttf"])
        #expect(Bundle.main.url(forResource: "Baloo2-Variable", withExtension: "ttf") != nil)
    }

    @Test("Each Baloo style loads by its PostScript name", arguments: ["Baloo2-Bold", "Baloo2-ExtraBold"])
    func balooLoads(_ name: String) throws {
        let font = try #require(UIFont(name: name, size: 28))
        #expect(font.fontName == name)
        #expect(font.familyName == "Baloo 2")
    }

    @Test("Display, title and button use Baloo 2 when it's installed")
    func balooStylesUseBaloo() {
        #expect(AppFont.display.face() == .baloo("Baloo2-ExtraBold"))
        #expect(AppFont.title.face() == .baloo("Baloo2-Bold"))
        #expect(AppFont.button.face() == .baloo("Baloo2-Bold"))
    }

    @Test("Without Baloo 2, styles fall back to SF Pro Rounded at a matching weight")
    func fallback() {
        let missing: (String) -> Bool = { _ in false }
        #expect(AppFont.display.face(isInstalled: missing) == .systemRounded(.heavy))
        #expect(AppFont.title.face(isInstalled: missing) == .systemRounded(.bold))
        #expect(AppFont.body.face(isInstalled: missing) == .systemRounded(.semibold))
    }

    @Test("Baloo 2 has every Spanish character the app writes")
    func spanishCharacters() throws {
        let font = try #require(UIFont(name: "Baloo2-Bold", size: 28)) as CTFont
        let characters = Array("áéíóúüñÁÉÍÓÚÜÑ¡¿…".utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        #expect(CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count))
        #expect(!glyphs.contains(0))
    }

    @Test("Titles and buttons stay fixed; body and captions grow but never go below 17 pt")
    func sizes() {
        #expect(AppFont.display.size(scaled: 80) == 44)
        #expect(AppFont.button.size(scaled: 10) == 26)
        #expect(AppFont.body.size(scaled: 30) == 30)
        #expect(AppFont.caption.size(scaled: 14) == 17)
        #expect(AppFont.allCases.allSatisfy { $0.size >= AppFont.minimumSize })
    }

    @Test("Only display text tightens Baloo 2's 1.6× line height, and never below the font size")
    func lineHeight() throws {
        let factor = try #require(AppFont.display.lineHeightFactor)
        #expect(factor >= 1.1 && factor < 1.6)
        #expect(AppFont.allCases.filter { $0.lineHeightFactor != nil } == [.display])
    }
}
