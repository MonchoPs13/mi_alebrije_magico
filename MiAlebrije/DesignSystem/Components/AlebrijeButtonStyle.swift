import AlebrijeCore
import SwiftUI

/// The look and feel of every button (PDF §3 "Buttons"): a candy-like surface in the button's meaning color,
/// 20 pt corners, a glossy top highlight and a darker 6 pt "3D" bottom edge. On press it shrinks to 0.94× with a
/// spring and plays a light haptic and a "pop".
///
/// ```swift
/// Button("…", action: next).buttonStyle(AlebrijeButtonStyle(meaning: .advance))
/// ```
///
/// Screens normally use ``BigButton``, ``CategoryButton`` or ``RoundLabeledButton``, which apply it.
struct AlebrijeButtonStyle: ButtonStyle {
    /// The surface color. Its label color comes from ``ColorToken/label``, which the contrast tests check.
    let fill: ColorToken
    /// The surface shape.
    let shape: ButtonSurfaceShape

    /// A button whose color says what it does (PDF §3: "Each button color always means the same thing").
    /// - Parameter meaning: What the button does.
    init(meaning: ButtonMeaning) {
        self.init(fill: meaning.fill)
    }

    /// A button in a category color, such as Cabeza (marigold) or Pintar (turquoise).
    /// - Parameters:
    ///   - fill: The surface color.
    ///   - shape: The surface shape. Rounded rectangle by default.
    init(fill: ColorToken, shape: ButtonSurfaceShape = .roundedRectangle) {
        self.fill = fill
        self.shape = shape
    }

    func makeBody(configuration: Configuration) -> some View {
        ButtonSurface(fill: fill, shape: shape) {
            configuration.label
        }
        .pressFeedback(isPressed: configuration.isPressed)
    }
}

/// The shape of a button surface.
enum ButtonSurfaceShape: Sendable {
    /// Pills and rounded squares, with the PDF's 20 pt corners.
    case roundedRectangle
    /// Round buttons: Deshacer, Borrar todo, the camera.
    case circle

    /// The SwiftUI shape.
    var shape: AnyShape {
        switch self {
        case .roundedRectangle: AnyShape(RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous))
        case .circle: AnyShape(Circle())
        }
    }
}

/// Draws the button surface behind some content: the darker bottom edge, the fill and the gloss, with the
/// content in the fill's label color. The view is `Metrics.buttonEdgeDepth` taller than the content, to make
/// room for the edge.
struct ButtonSurface<Content: View>: View {
    private let fill: ColorToken
    private let shape: ButtonSurfaceShape
    private let content: Content
    @Environment(\.isEnabled) private var isEnabled

    /// Creates a surface.
    /// - Parameters:
    ///   - fill: The surface color; the content takes its label color.
    ///   - shape: The surface shape.
    ///   - content: What goes on the surface.
    init(fill: ColorToken, shape: ButtonSurfaceShape, @ViewBuilder content: () -> Content) {
        self.fill = fill
        self.shape = shape
        self.content = content()
    }

    /// How much darker the 3D edge is than the fill.
    private static var edgeDarkening: Double { -0.22 }
    /// How bright the gloss is at the top edge; it fades out by the middle of the button. Kept low so labels
    /// near the top keep their contrast.
    private static var glossOpacity: Double { 0.28 }

    var body: some View {
        content
            .foregroundStyle(Color.token(fill.label))
            .background {
                ZStack {
                    shape.shape
                        .fill(Color.token(fill))
                        .brightness(Self.edgeDarkening)
                        .offset(y: Metrics.buttonEdgeDepth)
                    shape.shape
                        .fill(Color.token(fill))
                    shape.shape
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(Self.glossOpacity), .white.opacity(0)],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            }
            .padding(.bottom, Metrics.buttonEdgeDepth)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(Rectangle())
    }
}

extension View {
    /// The press behavior shared by every button (PDF §3): shrink to 0.94× with a spring, a light haptic and a
    /// "pop". Under Reduce Motion it darkens instead of shrinking (PDF §11).
    /// - Parameter isPressed: Whether the button is being pressed.
    /// - Returns: The view with the behavior.
    func pressFeedback(isPressed: Bool) -> some View {
        modifier(PressFeedback(isPressed: isPressed))
    }
}

private struct PressFeedback: ViewModifier {
    let isPressed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.soundPlayer) private var sounds
    @Environment(\.hapticPlayer) private var haptics

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? Metrics.pressedScale : 1)
            .brightness(isPressed && reduceMotion ? -0.12 : 0)
            .animation(reduceMotion ? nil : .spring(duration: Metrics.springDuration, bounce: 0.5), value: isPressed)
            .onChange(of: isPressed) { _, pressed in
                guard pressed else { return }
                sounds?.play(.pop)
                haptics?.play(.tap)
            }
    }
}
