import AlebrijeCore
import SwiftUI

/// The "fantasmita pintor" (PDF §3 "Character style"): a chibi ghost with big eyes, a purple painter's beret
/// and paint dots, drawn with shapes until the illustrated version exists. It bobs gently, and holds still
/// under Reduce Motion. Decoration, hidden from VoiceOver: what it says is in ``GhostTip``.
///
/// Give it a square frame; it draws to fit. In small places where motion would distract, such as the avatar in
/// the top bar, pass `floats: false`.
struct GhostMascot: View {
    private let floats: Bool

    /// Creates the ghost.
    /// - Parameter floats: Whether it bobs gently. It never does under Reduce Motion.
    init(floats: Bool = true) {
        self.floats = floats
    }

    var body: some View {
        let ghost = Canvas { context, size in
            GhostDrawing.draw(in: &context, unit: min(size.width, size.height))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        if floats {
            ghost.bobbing()
        } else {
            ghost
        }
    }
}

/// Draws the ghost. Free of actor isolation, so `Canvas` can call it however it renders.
enum GhostDrawing {
    /// Draws the ghost in the top-left square of side `unit`.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - unit: The square's side.
    static func draw(in context: inout GraphicsContext, unit: CGFloat) {
        let outline = GraphicsContext.Shading.color(Color.token(.bgNightDeep))
        let lineWidth = max(1.5, unit * 0.035)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: unit * x, y: unit * y) }
        func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
            CGRect(x: unit * x, y: unit * y, width: unit * width, height: unit * height)
        }

        // Body: a dome on top, straight sides, three soft scallops at the bottom.
        var body = Path()
        body.move(to: point(0.2, 0.9))
        body.addLine(to: point(0.2, 0.5))
        body.addArc(
            center: point(0.5, 0.5), radius: unit * 0.3, startAngle: .degrees(180), endAngle: .degrees(360),
            clockwise: false)
        body.addLine(to: point(0.8, 0.9))
        let scallop: CGFloat = 0.2
        for index in 0..<3 {
            let right = 0.8 - CGFloat(index) * scallop
            body.addQuadCurve(
                to: point(right - scallop, 0.9),
                control: point(right - scallop / 2, index.isMultiple(of: 2) ? 0.98 : 0.82))
        }
        body.closeSubpath()
        context.fill(body, with: .color(Color.token(.crema)))
        context.stroke(body, with: outline, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))

        // Cheeks, eyes with highlights, and a small smile.
        for cheekX: CGFloat in [0.3, 0.7] {
            context.fill(
                Path(ellipseIn: rect(cheekX - 0.06, 0.6, 0.12, 0.06)),
                with: .color(Color.token(.rosaMexicano).opacity(0.55)))
        }
        for eyeX: CGFloat in [0.39, 0.61] {
            context.fill(Path(ellipseIn: rect(eyeX - 0.06, 0.42, 0.12, 0.16)), with: outline)
            context.fill(Path(ellipseIn: rect(eyeX - 0.03, 0.45, 0.045, 0.045)), with: .color(.white))
        }
        var smile = Path()
        smile.move(to: point(0.45, 0.63))
        smile.addQuadCurve(to: point(0.55, 0.63), control: point(0.5, 0.69))
        context.stroke(smile, with: outline, style: StrokeStyle(lineWidth: lineWidth * 0.8, lineCap: .round))

        // Painter's beret, tilted, with its little stem.
        var beret = context
        beret.translateBy(x: unit * 0.46, y: unit * 0.2)
        beret.rotate(by: .degrees(-14))
        let cap = Path(ellipseIn: CGRect(x: -unit * 0.22, y: -unit * 0.08, width: unit * 0.44, height: unit * 0.16))
        beret.fill(cap, with: .color(Color.token(.moradoJugar)))
        beret.stroke(cap, with: outline, lineWidth: lineWidth)
        let stem = Path(ellipseIn: CGRect(x: -unit * 0.03, y: -unit * 0.13, width: unit * 0.06, height: unit * 0.06))
        beret.fill(stem, with: .color(Color.token(.moradoJugar)))
        beret.stroke(stem, with: outline, lineWidth: lineWidth * 0.8)

        // Paint dots on the body.
        let dots: [(CGRect, ColorToken)] = [
            (rect(0.62, 0.74, 0.08, 0.08), .marigold), (rect(0.29, 0.77, 0.06, 0.06), .turquesa),
            (rect(0.5, 0.8, 0.05, 0.05), .rosaMexicano),
        ]
        for (dot, color) in dots {
            context.fill(Path(ellipseIn: dot), with: .color(Color.token(color)))
        }
    }
}

/// The ghost with a speech bubble: hints, empty states and friendly error messages (PDF §3: at most 8 words,
/// informal "tú", never blaming the child).
///
/// ```swift
/// GhostTip(failure.messageKey, identifier: "profile.nameHint")   // "¡Escribe tu nombre!"
/// ```
///
/// It takes a `String` key because messages usually come from logic, such as `NameValidator.Failure.messageKey`.
/// VoiceOver reads the message; the ghost is decoration. The bubble grows with the user's text size.
struct GhostTip: View {
    private let messageKey: String
    private let identifier: String?

    /// Size of the ghost beside the bubble.
    private static var ghostSize: CGFloat { 72 }
    /// Size of the bubble's tail.
    private static var tailSize: CGFloat { 14 }

    /// Creates a tip.
    /// - Parameters:
    ///   - messageKey: The message's key in `Localizable.xcstrings`.
    ///   - identifier: The message's accessibility identifier, for UI tests.
    init(_ messageKey: String, identifier: String? = nil) {
        self.messageKey = messageKey
        self.identifier = identifier
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: Self.tailSize) {
            GhostMascot()
                .frame(width: Self.ghostSize, height: Self.ghostSize)
            Text(LocalizedStringKey(messageKey))
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.bgNight))
                .fixedSize(horizontal: false, vertical: true)
                .padding(Metrics.itemSpacing)
                .background(alignment: .bottomLeading) {
                    SpeechBubbleShape(tailSize: Self.tailSize)
                        .fill(Color.token(.crema))
                }
                .accessibilityIdentifier(identifier ?? "")
            Spacer(minLength: 0)
        }
    }
}

/// A rounded bubble with a small tail on the bottom-left, pointing at the ghost.
private struct SpeechBubbleShape: Shape {
    let tailSize: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: Metrics.cornerRadius, style: .continuous)
        let tailBase = rect.maxY - Metrics.cornerRadius
        path.move(to: CGPoint(x: rect.minX + 1, y: tailBase - tailSize))
        path.addLine(to: CGPoint(x: rect.minX - tailSize, y: rect.maxY - tailSize / 2))
        path.addLine(to: CGPoint(x: rect.minX + 1, y: tailBase))
        path.closeSubpath()
        return path
    }
}

#Preview("Ghost tips") {
    VStack(spacing: Metrics.itemSpacing * 2) {
        GhostTip("decorator.hint.paint")
        GhostMascot().frame(width: 140, height: 140)
    }
    .padding(.horizontal, Metrics.screenMargin)
    .contentColumn()
}

#Preview("Ghost tip, largest text") {
    GhostTip("decorator.hint.paint")
        .padding(.horizontal, Metrics.screenMargin)
        .contentColumn()
        .dynamicTypeSize(AppFont.largestTextSize)
}
