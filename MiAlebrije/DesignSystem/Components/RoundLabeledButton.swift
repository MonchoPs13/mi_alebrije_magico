import AlebrijeCore
import SwiftUI

/// A round button with its label underneath (PDF §3: "Every icon button has a visible text label"): Deshacer and
/// Borrar todo on Screen 5 (56 pt), the camera on Screen 7 (72 pt).
///
/// The circle and the label are one button, so tapping the label works too. VoiceOver reads the label. At large
/// text sizes the label wraps onto a second line instead of pushing the row wider than the screen.
///
/// The label goes under the circle, or to its left (`.leading`) where height is scarce, as in the column beside
/// Screen 5's canvas.
struct RoundLabeledButton: View {
    /// The two sizes the PDF uses.
    enum Size: Sendable {
        /// 56 pt: Deshacer, Borrar todo (`Metrics.secondaryButtonSize`).
        case regular
        /// 72 pt: the camera (`Metrics.cameraButtonSize`).
        case large

        /// The circle's diameter.
        var diameter: CGFloat {
            switch self {
            case .regular: Metrics.secondaryButtonSize
            case .large: Metrics.cameraButtonSize
            }
        }
    }

    /// Where the label sits.
    enum LabelPosition: Sendable {
        /// Under the circle.
        case below
        /// To the left of the circle, right-aligned, wrapping onto a second line past 1.5 diameters.
        case leading
    }

    private let titleKey: LocalizedStringKey
    private let icon: String
    private let color: ColorToken
    private let size: Size
    private let labelPosition: LabelPosition
    private let identifier: String
    private let action: () -> Void

    /// Creates a round button.
    /// - Parameters:
    ///   - titleKey: The label's key in `Localizable.xcstrings`, shown under the circle.
    ///   - icon: An SF Symbol name, drawn in the circle.
    ///   - color: The circle's color, such as `.azulFotos` for the camera.
    ///   - size: 56 or 72 pt.
    ///   - labelPosition: Under the circle (default) or to its left.
    ///   - identifier: The accessibility identifier, for UI tests.
    ///   - action: What happens on tap.
    init(
        _ titleKey: LocalizedStringKey,
        icon: String,
        color: ColorToken,
        size: Size = .regular,
        labelPosition: LabelPosition = .below,
        identifier: String,
        action: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        self.icon = icon
        self.color = color
        self.size = size
        self.labelPosition = labelPosition
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(titleKey)
        }
        .buttonStyle(
            RoundLabeledButtonStyle(icon: icon, color: color, diameter: size.diameter, labelPosition: labelPosition)
        )
        .accessibilityIdentifier(identifier)
    }
}

/// Draws the circle with the icon, and the button's label (a `Text`) in cream, under it or to its left.
private struct RoundLabeledButtonStyle: ButtonStyle {
    let icon: String
    let color: ColorToken
    let diameter: CGFloat
    let labelPosition: RoundLabeledButton.LabelPosition

    func makeBody(configuration: Configuration) -> some View {
        Group {
            switch labelPosition {
            case .below:
                VStack(spacing: Metrics.itemSpacing / 3) {
                    circle(pressed: configuration.isPressed)
                    label(configuration, alignment: .center)
                }
            case .leading:
                HStack(spacing: Metrics.itemSpacing / 3) {
                    label(configuration, alignment: .trailing)
                        .frame(maxWidth: diameter * 1.5, alignment: .trailing)
                    circle(pressed: configuration.isPressed)
                }
            }
        }
        .contentShape(Rectangle())
    }

    private func circle(pressed: Bool) -> some View {
        ButtonSurface(fill: color, shape: .circle) {
            Image(systemName: icon)
                .font(.system(size: diameter * 0.42, weight: .bold, design: .rounded))
                .frame(width: diameter, height: diameter)
                .accessibilityHidden(true)
        }
        .pressFeedback(isPressed: pressed)
    }

    private func label(_ configuration: Configuration, alignment: TextAlignment) -> some View {
        configuration.label
            .alebrijeFont(.caption)
            .foregroundStyle(Color.token(.crema))
            .multilineTextAlignment(alignment)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview("Round buttons") {
    HStack(alignment: .top, spacing: Metrics.itemSpacing * 2) {
        RoundLabeledButton("action.undo", icon: "arrow.uturn.backward", color: .moradoJugar, identifier: "undo") {}
        RoundLabeledButton("action.clearAll", icon: "trash.fill", color: .rojoRegresar, identifier: "clear") {}
        RoundLabeledButton("action.photo", icon: "camera.fill", color: .azulFotos, size: .large, identifier: "camera") {
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.token(.bgNight))
}
