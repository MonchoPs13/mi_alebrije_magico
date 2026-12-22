import AlebrijeCore
import SwiftUI

extension Color {
    /// The app's only way to get a color (ADR 0009): `Color.token(.marigold)`.
    ///
    /// Reads the color set that `make color-assets` generated from ``ColorToken``, so the value is the one the
    /// contrast tests checked. Feature code never uses hex values or `Color(red:green:blue:)`.
    /// - Parameter token: A color from the design system's table.
    /// - Returns: The named color from the asset catalog.
    static func token(_ token: ColorToken) -> Color {
        Color(token.rawValue)
    }
}

extension Color {
    /// A color that is **content**, not design: a paint pot from the catalog (`PaintColor.rgba`), which the art
    /// team can change without touching code (PDF §7: colors are stored by catalog ID). Only the renderer uses it;
    /// screens still use ``token(_:)``.
    /// - Parameter rgba: The catalog color's sRGB components.
    /// - Returns: The color.
    static func content(_ rgba: RGBA) -> Color {
        Color(.sRGB, red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.alpha)
    }

    /// An unpainted region (PDF §7: `colorID` nil means white).
    static let unpainted = Color.content(RGBA(rgb: 0xFFFFFF))
}
