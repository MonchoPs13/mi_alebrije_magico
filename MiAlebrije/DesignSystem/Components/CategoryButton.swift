import AlebrijeCore
import SwiftUI

/// A square category or tool button (PDF §5 Screens 4 and 5): Cabeza, Cuerpo, Alas, Cola; Pintar, Patrones,
/// Brillo, Flores. About 80 × 88 pt, an icon above a label.
///
/// The selected one lifts to 1.08× and gets a marigold ring and glow, so color is never the only signal
/// (PDF §11). VoiceOver hears it as selected ("seleccionado") through the `.isSelected` trait.
///
/// Labels inside these fixed-size buttons stop growing at the "Large" text size so they still fit; the
/// screens show the same words elsewhere.
struct CategoryButton: View {
    private let titleKey: LocalizedStringKey
    private let icon: String
    private let color: ColorToken
    private let isSelected: Bool
    private let identifier: String
    private let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Width of the selection ring.
    private static var ringWidth: CGFloat { 4 }
    /// Size of the icon.
    private static var iconSize: CGFloat { 30 }

    /// Creates a category button.
    /// - Parameters:
    ///   - titleKey: The label's key in `Localizable.xcstrings`.
    ///   - icon: An SF Symbol name.
    ///   - color: The category's color, such as `.marigold` for Cabeza (PDF §5 Screen 4).
    ///   - isSelected: Whether it's the active category or tool.
    ///   - identifier: The accessibility identifier, for UI tests.
    ///   - action: What happens on tap.
    init(
        _ titleKey: LocalizedStringKey,
        icon: String,
        color: ColorToken,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        self.icon = icon
        self.color = color
        self.isSelected = isSelected
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: Metrics.itemSpacing / 3) {
                Image(systemName: icon)
                    .font(.system(size: Self.iconSize, weight: .bold, design: .rounded))
                    .accessibilityHidden(true)
                Text(titleKey)
                    .alebrijeFont(.caption)
                    .lineLimit(1)
                    .dynamicTypeSize(...DynamicTypeSize.large)
            }
            .frame(maxWidth: Metrics.categoryButtonSize.width, minHeight: Metrics.categoryButtonSize.height)
        }
        .buttonStyle(AlebrijeButtonStyle(fill: color))
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: Metrics.cornerRadius + Self.ringWidth, style: .continuous)
                    .strokeBorder(Color.token(.marigold), lineWidth: Self.ringWidth)
                    .padding(-Self.ringWidth * 1.5)
            }
        }
        .shadow(color: Color.token(.marigold).opacity(isSelected ? 0.7 : 0), radius: Metrics.itemSpacing)
        .scaleEffect(isSelected ? Metrics.selectedCategoryScale : 1)
        .animation(reduceMotion ? nil : .spring(duration: Metrics.springDuration), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

#Preview("Category buttons") {
    HStack(spacing: Metrics.itemSpacing) {
        CategoryButton("category.head", icon: "face.smiling", color: .marigold, isSelected: true, identifier: "head") {}
        CategoryButton(
            "category.body", icon: "pawprint.fill", color: .rosaMexicano, isSelected: false, identifier: "body"
        ) {}
        CategoryButton("category.wings", icon: "bird.fill", color: .moradoJugar, isSelected: false, identifier: "wings")
        {}
        CategoryButton("category.tail", icon: "tornado", color: .turquesa, isSelected: false, identifier: "tail") {}
    }
    .padding(.horizontal, Metrics.screenMargin)
    .frame(maxHeight: .infinity)
    .background(Color.token(.bgNight))
}
