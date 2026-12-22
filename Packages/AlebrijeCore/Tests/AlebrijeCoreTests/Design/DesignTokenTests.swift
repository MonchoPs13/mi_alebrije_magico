import Testing

@testable import AlebrijeCore

@Suite("Contrast math (WCAG 2.x)")
struct ContrastTests {
    let black = RGBA(rgb: 0x000000)
    let white = RGBA(rgb: 0xFFFFFF)

    @Test("Black on white is 21:1, a color on itself is 1:1, and order doesn't matter")
    func referenceValues() {
        #expect(abs(Contrast.ratio(black, white) - 21) < 1e-9)
        #expect(abs(Contrast.ratio(white, black) - 21) < 1e-9)
        #expect(abs(Contrast.ratio(white, white) - 1) < 1e-9)
    }

    @Test("Gray #777777 on white is the well-known 4.48:1, just below AA")
    func publishedPair() {
        let ratio = Contrast.ratio(RGBA(rgb: 0x777777), white)
        #expect(abs(ratio - 4.48) < 0.01)
        #expect(ratio < Contrast.minimumRatio(forTextSize: Contrast.smallestTextSize))
    }

    @Test("PDF §11: 4.5:1 below 24 pt, 3:1 from 24 pt up")
    func minimumRatio() {
        #expect(Contrast.minimumRatio(forTextSize: 17) == 4.5)
        #expect(Contrast.minimumRatio(forTextSize: 23.9) == 4.5)
        #expect(Contrast.minimumRatio(forTextSize: 24) == 3)
        #expect(Contrast.minimumRatio(forTextSize: 48) == 3)
    }

    @Test("RGBA(rgb:) and RGBA(hex:) agree")
    func rgbInitializer() {
        #expect(RGBA(rgb: 0x1A1F5C) == RGBA(hex: "#1A1F5C"))
    }
}

@Suite("Color tokens")
struct ColorTokenTests {
    @Test("Token values are the PDF §3 values (red and pink adjusted for contrast) plus the shine colors")
    func approvedValues() {
        let expected: [ColorToken: String] = [
            .bgNight: "#1A1F5C", .bgNightDeep: "#12153F", .marigold: "#FF8C1A",
            .verdeAvanzar: "#3CC43C", .rojoRegresar: "#D64126", .moradoJugar: "#8A3FD9",
            .coralGuardar: "#FF6B6B", .azulFotos: "#1E8FE6", .rosaMexicano: "#E11C7B",
            .turquesa: "#1FB5B5", .crema: "#FFF6E5", .white: "#FFFFFF",
            // Shine colors, approved with SPEC-rendering (2026-12-22).
            .shineGoldLight: "#F2C14E", .shineGoldDark: "#B8860B", .shineStar: "#FFFFFF",
        ]
        #expect(Set(expected.keys) == Set(ColorToken.allCases))
        for token in ColorToken.allCases {
            #expect(token.hex == expected[token], "\(token)")
            #expect(RGBA(hex: token.hex) == token.rgba, "\(token)")
        }
    }

    @Test("Hex strings keep leading zeros")
    func hexPadding() {
        #expect(ColorToken.bgNightDeep.hex == "#12153F")
        #expect(ColorToken.allCases.allSatisfy { $0.hex.count == 7 })
    }

    @Test(
        "PDF §11: every color's label reaches the minimum even at the smallest text size",
        arguments: ColorToken.allCases)
    func labelContrast(fill: ColorToken) {
        let ratio = Contrast.ratio(fill.rgba, fill.label.rgba)
        #expect(ratio >= Contrast.minimumRatio(forTextSize: Contrast.smallestTextSize), "\(fill) → \(ratio)")
    }

    @Test("Labels are navy on bright colors, white on dark buttons, cream on the night backgrounds")
    func labelChoice() {
        for fill in [ColorToken.verdeAvanzar, .coralGuardar, .turquesa, .marigold, .azulFotos] {
            #expect(fill.label == .bgNightDeep, "\(fill)")
        }
        for fill in [ColorToken.moradoJugar, .rojoRegresar, .rosaMexicano] {
            #expect(fill.label == .white, "\(fill)")
        }
        #expect(ColorToken.bgNight.label == .crema)
        #expect(ColorToken.bgNightDeep.label == .crema)
    }

    @Test("Cream text on the night background, and marigold titles, are easy to read")
    func textOnBackground() {
        let minimum = Contrast.minimumRatio(forTextSize: Contrast.smallestTextSize)
        #expect(Contrast.ratio(ColorToken.crema.rgba, ColorToken.bgNight.rgba) >= minimum)
        #expect(Contrast.ratio(ColorToken.marigold.rgba, ColorToken.bgNight.rgba) >= minimum)
    }
}

@Suite("Button meanings")
struct ButtonMeaningTests {
    @Test("PDF §3: each meaning has its own color")
    func fills() {
        #expect(ButtonMeaning.advance.fill == .verdeAvanzar)
        #expect(ButtonMeaning.back.fill == .rojoRegresar)
        #expect(ButtonMeaning.play.fill == .moradoJugar)
        #expect(ButtonMeaning.save.fill == .coralGuardar)
        #expect(ButtonMeaning.photos.fill == .azulFotos)
        #expect(Set(ButtonMeaning.allCases.map(\.fill)).count == ButtonMeaning.allCases.count)
    }

    @Test("A button's label is its fill's label color", arguments: ButtonMeaning.allCases)
    func labels(meaning: ButtonMeaning) {
        #expect(meaning.label == meaning.fill.label)
    }
}
