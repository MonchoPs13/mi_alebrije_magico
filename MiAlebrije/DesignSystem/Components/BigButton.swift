import AlebrijeCore
import SwiftUI

/// The big, full-width button of Screens 2–8 (PDF §3): at least 64 pt tall, colored by what it does, with an
/// optional SF Symbol next to the label.
///
/// ```swift
/// BigButton("nav.next", icon: "arrow.right", iconSide: .trailing, meaning: .advance, identifier: "builder.next") {
///     router.next()
/// }
/// ```
///
/// It takes the whole width it's given; the screen provides the 24 pt side margins (`Metrics.screenMargin`).
/// The icon is decoration: VoiceOver reads only the label.
struct BigButton: View {
    /// Which side of the label the icon goes on.
    enum IconSide: Sendable {
        /// Before the label, like "← Anterior".
        case leading
        /// After the label, like "Siguiente →".
        case trailing
    }

    private let titleKey: LocalizedStringKey
    private let icon: String?
    private let iconSide: IconSide
    private let meaning: ButtonMeaning
    private let identifier: String
    private let action: () -> Void

    /// Creates a big button.
    /// - Parameters:
    ///   - titleKey: The label's key in `Localizable.xcstrings`.
    ///   - icon: An SF Symbol name, or `nil` for text only.
    ///   - iconSide: Where the icon goes.
    ///   - meaning: What the button does, which sets its color (PDF §3).
    ///   - identifier: The accessibility identifier, for UI tests.
    ///   - action: What happens on tap.
    init(
        _ titleKey: LocalizedStringKey,
        icon: String? = nil,
        iconSide: IconSide = .leading,
        meaning: ButtonMeaning,
        identifier: String,
        action: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        self.icon = icon
        self.iconSide = iconSide
        self.meaning = meaning
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.itemSpacing) {
                if iconSide == .leading { iconView }
                Text(titleKey)
                    .lineLimit(1)
                    .minimumScaleFactor(AppFont.minimumSize / AppFont.button.size)
                if iconSide == .trailing { iconView }
            }
            .alebrijeFont(.button)
            .padding(.horizontal, Metrics.itemSpacing)
            .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight)
        }
        .buttonStyle(AlebrijeButtonStyle(meaning: meaning))
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private var iconView: some View {
        if let icon {
            Image(systemName: icon)
                .fontWeight(.heavy)
                .accessibilityHidden(true)
        }
    }
}

/// Two big buttons side by side, sharing the width with 12 pt between them (PDF §3), like "¡A Jugar!" and
/// "¡Guardar!" on Screen 6.
struct BigButtonPair<Leading: View, Trailing: View>: View {
    private let leading: Leading
    private let trailing: Trailing

    /// Creates the pair.
    /// - Parameters:
    ///   - leading: The left button, usually a ``BigButton``.
    ///   - trailing: The right button.
    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            leading
            trailing
        }
    }
}

#Preview("Big buttons") {
    VStack(spacing: Metrics.itemSpacing) {
        BigButton("nav.next", icon: "arrow.right", iconSide: .trailing, meaning: .advance, identifier: "next") {}
        BigButtonPair {
            BigButton("action.play", icon: "party.popper.fill", meaning: .play, identifier: "play") {}
        } trailing: {
            BigButton("action.save", icon: "heart.fill", meaning: .save, identifier: "save") {}
        }
        BigButton("nav.back", icon: "arrow.left", meaning: .back, identifier: "back") {}
        BigButton("nav.gallery", icon: "photo.on.rectangle", meaning: .photos, identifier: "photos") {}
        BigButton("nav.next", meaning: .advance, identifier: "disabled") {}.disabled(true)
    }
    .padding(.horizontal, Metrics.screenMargin)
    .frame(maxHeight: .infinity)
    .background(Color.token(.bgNight))
    .environment(\.soundPlayer, RecordingSoundPlayer())
    .environment(\.hapticPlayer, RecordingHapticPlayer())
}
