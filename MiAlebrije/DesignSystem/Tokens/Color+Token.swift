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
