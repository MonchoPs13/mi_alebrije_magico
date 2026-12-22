import Foundation

/// The app's named colors (PDF §3 "Colors and their meaning").
///
/// This table is the single source of the color values. `make color-assets` generates the app's
/// asset-catalog color sets from it, and the app reads colors only by token name, never by hex value.
/// Keeping the values here, in Foundation-only code, lets the contrast rule of PDF §11 be tested on Linux.
///
/// Two values differ from the PDF so that white labels reach 4.5:1 (SPEC-design-system §2.2, option A):
/// ``rojoRegresar`` (PDF `#D9452B`) and ``rosaMexicano`` (PDF `#E6338A`). The illustrator confirms the
/// final values; any change must keep `DesignTokenTests` passing.
public enum ColorToken: String, CaseIterable, Sendable {
    /// Screen background, with a radial glow behind the character.
    case bgNight
    /// Cards, carousel trays, gallery tiles and sheets. Also the dark label color on bright buttons.
    case bgNightDeep
    /// Titles, the Cabeza button and the active-selection glow ring.
    case marigold
    /// Move forward or finish: "+ Crear Alebrije", "Siguiente", "Terminar", "¡A crear!".
    case verdeAvanzar
    /// Go back or leave: "Anterior", "Atrás", "Salir", and destructive actions such as Borrar.
    case rojoRegresar
    /// Play: "¡A Jugar!"; also the Alas button and carousel arrows.
    case moradoJugar
    /// Save: "¡Guardar!".
    case coralGuardar
    /// Photos: "Mis Fotos", "Tomar nueva foto" and the camera button.
    case azulFotos
    /// The Cuerpo button and highlights.
    case rosaMexicano
    /// The Cola button and the Pintar tool.
    case turquesa
    /// Text on dark backgrounds, and text fields.
    case crema
    /// Label text on the darker button colors. Not in the PDF table; added for the contrast fix.
    case white
    /// The light end of the Dorado shine and its sweeping band (PDF §5 Screen 5 names the effect, not the colors).
    case shineGoldLight
    /// The dark end of the Dorado shine.
    case shineGoldDark
    /// The twinkling stars of the Estrellitas shine.
    case shineStar

    /// The color as `0xRRGGBB`.
    public var rgb: UInt32 {
        switch self {
        case .bgNight: 0x1A1F5C
        case .bgNightDeep: 0x12153F
        case .marigold: 0xFF8C1A
        case .verdeAvanzar: 0x3CC43C
        case .rojoRegresar: 0xD64126
        case .moradoJugar: 0x8A3FD9
        case .coralGuardar: 0xFF6B6B
        case .azulFotos: 0x1E8FE6
        case .rosaMexicano: 0xE11C7B
        case .turquesa: 0x1FB5B5
        case .crema: 0xFFF6E5
        case .white: 0xFFFFFF
        case .shineGoldLight: 0xF2C14E
        case .shineGoldDark: 0xB8860B
        case .shineStar: 0xFFFFFF
        }
    }

    /// The color as an opaque ``RGBA``.
    public var rgba: RGBA { RGBA(rgb: rgb) }

    /// The color as `#RRGGBB`, upper case.
    public var hex: String {
        let digits = String(rgb, radix: 16, uppercase: true)
        return "#" + String(repeating: "0", count: 6 - digits.count) + digits
    }

    /// The color for text and icons drawn on top of this color.
    ///
    /// Navy on the bright colors, white on the darker ones, cream on the night backgrounds
    /// (SPEC-design-system §2.2). Every pair reaches 4.5:1, so labels of any size pass PDF §11.
    public var label: ColorToken {
        switch self {
        case .bgNight, .bgNightDeep: .crema
        case .verdeAvanzar, .coralGuardar, .turquesa, .marigold, .azulFotos, .crema, .white: .bgNightDeep
        case .shineGoldLight, .shineGoldDark, .shineStar: .bgNightDeep
        case .moradoJugar, .rojoRegresar, .rosaMexicano: .white
        }
    }
}
