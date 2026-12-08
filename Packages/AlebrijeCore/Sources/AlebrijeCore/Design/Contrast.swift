import Foundation

/// Color contrast as defined by WCAG 2.x, used to enforce PDF §11 "Contrast".
public enum Contrast {
    /// The smallest text size the app uses, in points (PDF §3: "Nothing in the app is smaller than 17 pt").
    public static let smallestTextSize: Double = 17

    /// From this size on, in points, text counts as large and needs only 3:1 (PDF §11).
    public static let largeTextSize: Double = 24

    /// The WCAG relative luminance of an opaque color, from 0 (black) to 1 (white).
    /// - Parameter color: The color; its alpha is ignored.
    /// - Returns: The luminance.
    public static func relativeLuminance(_ color: RGBA) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
    }

    /// The contrast ratio between two opaque colors, from 1 (same color) to 21 (black and white).
    /// The order of the arguments doesn't matter.
    /// - Parameters:
    ///   - first: One color.
    ///   - second: The other color.
    /// - Returns: The ratio.
    public static func ratio(_ first: RGBA, _ second: RGBA) -> Double {
        let (a, b) = (relativeLuminance(first), relativeLuminance(second))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// The minimum ratio PDF §11 requires for text of a given size: 4.5, or 3 from 24 pt up.
    /// - Parameter points: The font size in points.
    /// - Returns: The required ratio.
    public static func minimumRatio(forTextSize points: Double) -> Double {
        points >= largeTextSize ? 3 : 4.5
    }
}
