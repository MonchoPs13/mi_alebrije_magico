import SwiftUI
import UIKit

/// The app's five text styles (PDF §3 "Typography"). Apply one with ``SwiftUI/View/alebrijeFont(_:)``:
///
/// ```swift
/// Text("builder.title").alebrijeFont(.display)
/// ```
///
/// Titles and buttons use Baloo 2 at fixed sizes (PDF §11: "titles may stay fixed"). Body text and captions use
/// SF Pro Rounded and grow with the user's text size, up to ``largestTextSize``, never below 17 pt.
enum AppFont: CaseIterable, Sendable {
    /// Screen titles, such as "¡Arma tu Alebrije!". Baloo 2 ExtraBold, 44 pt (PDF: 40–48).
    case display
    /// Section titles and names on cards. Baloo 2 Bold, 28 pt.
    case title
    /// Button labels. Baloo 2 Bold, 26 pt (PDF: 24–28).
    case button
    /// Messages and fact cards. SF Pro Rounded Semibold, 21 pt (PDF: 20–22); grows with Dynamic Type.
    case body
    /// Small labels. SF Pro Rounded Medium, 17 pt; grows with Dynamic Type.
    case caption

    /// Where a style's letters come from.
    enum Face: Hashable, Sendable {
        /// A bundled Baloo 2 style, by PostScript name.
        case baloo(String)
        /// SF Pro Rounded at a weight.
        case systemRounded(Font.Weight)
    }

    /// "Nothing in the app is smaller than 17 pt" (PDF §3).
    static let minimumSize: CGFloat = 17

    /// The largest text size the app follows: Accessibility Medium (PDF §11). The app root applies it with
    /// `.dynamicTypeSize(...AppFont.largestTextSize)`.
    static let largestTextSize = DynamicTypeSize.accessibility1

    /// The size at the default text size, in points.
    var size: CGFloat {
        switch self {
        case .display: 44
        case .title: 28
        case .button: 26
        case .body: 21
        case .caption: 17
        }
    }

    /// The font the style is designed for. Baloo 2 is one variable font file; each weight is a named style
    /// inside it with its own PostScript name (see `Resources/Fonts/README.md`).
    var preferredFace: Face {
        switch self {
        case .display: .baloo("Baloo2-ExtraBold")
        case .title, .button: .baloo("Baloo2-Bold")
        case .body: .systemRounded(.semibold)
        case .caption: .systemRounded(.medium)
        }
    }

    /// The text style a growing style scales with, or `nil` for fixed styles.
    var scalesWith: Font.TextStyle? {
        switch self {
        case .display, .title, .button: nil
        case .body: .body
        case .caption: .callout
        }
    }

    /// The weight of the SF Pro Rounded font used when Baloo 2 can't be loaded, so a missing font file
    /// changes the letters but never the size or the boldness.
    var fallbackWeight: Font.Weight {
        switch self {
        case .display: .heavy
        case .title, .button: .bold
        case .body: .semibold
        case .caption: .medium
        }
    }

    /// The face to draw with.
    /// - Parameter isInstalled: Whether a font with this PostScript name can be loaded. Tests replace it.
    /// - Returns: ``preferredFace``, or SF Pro Rounded if the Baloo style isn't available.
    func face(isInstalled: (String) -> Bool = AppFont.isInstalled) -> Face {
        if case .baloo(let name) = preferredFace, !isInstalled(name) {
            return .systemRounded(fallbackWeight)
        }
        return preferredFace
    }

    /// The size to draw at.
    /// - Parameter scaled: ``size`` scaled for the user's text size.
    /// - Returns: The fixed size for titles and buttons; otherwise the scaled size, at least ``minimumSize``.
    func size(scaled: CGFloat) -> CGFloat {
        scalesWith == nil ? size : max(scaled, Self.minimumSize)
    }

    /// The SwiftUI font at a given size.
    /// - Parameter size: The size in points, from ``size(scaled:)``.
    /// - Returns: The font.
    func font(size: CGFloat) -> Font {
        switch face() {
        case .baloo(let name): .custom(name, fixedSize: size)
        case .systemRounded(let weight): .system(size: size, weight: weight, design: .rounded)
        }
    }

    /// The distance between lines of wrapped text, as a multiple of the font size, or `nil` for the font's own.
    /// Baloo 2 asks for 1.6× (its ascender and descender leave room for stacked accents), which spreads a
    /// two-line title too far apart, so display text uses 1.15×. Applied on iOS 26 and later only, where
    /// `lineHeight(_:)` exists; earlier versions keep the wider spacing.
    var lineHeightFactor: Double? {
        self == .display ? 1.15 : nil
    }

    /// Whether the app can load a font by PostScript name.
    /// - Parameter postScriptName: For example `"Baloo2-Bold"`.
    /// - Returns: `true` if `UIFont` finds it.
    static func isInstalled(_ postScriptName: String) -> Bool {
        UIFont(name: postScriptName, size: minimumSize) != nil
    }
}

extension View {
    /// Sets one of the app's text styles (PDF §3). The only way feature code sets a font.
    /// - Parameter style: The style.
    /// - Returns: The view with the font applied.
    func alebrijeFont(_ style: AppFont) -> some View {
        modifier(AppFontModifier(style: style))
    }
}

/// Applies an ``AppFont``, scaling body text and captions with the user's text size.
private struct AppFontModifier: ViewModifier {
    let style: AppFont
    @ScaledMetric private var scaledSize: CGFloat

    init(style: AppFont) {
        self.style = style
        _scaledSize = ScaledMetric(wrappedValue: style.size, relativeTo: style.scalesWith ?? .body)
    }

    func body(content: Content) -> some View {
        let styled = content.font(style.font(size: style.size(scaled: scaledSize)))
        if #available(iOS 26.0, *) {
            styled.lineHeight(style.lineHeightFactor.map { AttributedString.LineHeight.multiple(factor: $0) })
        } else {
            styled
        }
    }
}
