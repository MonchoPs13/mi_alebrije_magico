import AlebrijeCore
import SwiftUI

/// A string of cut-paper flags (papel picado) across the top of title banners and Screen 1 (PDF §3, §5). Drawn
/// with shapes in the token colors, so it needs no art. The flags sway gently; under Reduce Motion they hang
/// still (PDF §11). It's decoration, hidden from VoiceOver.
///
/// Give it a height (about 52 pt); the number of flags follows from the width.
struct PapelPicadoView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                PapelPicadoDrawing.draw(in: &context, size: size, time: time)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Draws the string and its flags. Kept apart from the view, and free of actor isolation, so `Canvas` can call
/// it however it renders.
enum PapelPicadoDrawing {
    /// Flag colors, left to right, repeating.
    static let colors: [ColorToken] = [.rosaMexicano, .marigold, .verdeAvanzar, .moradoJugar, .turquesa, .azulFotos]
    /// Width of one flag, in points.
    static let flagWidth: CGFloat = 40
    /// Space between flags.
    static let gap: CGFloat = 6
    /// Largest sway angle, in radians (about 4°).
    static let swayAngle = 0.07
    /// Seconds for one full sway.
    static let swayPeriod = 3.2
    /// How far below the top edge the string hangs.
    static let stringY: CGFloat = 3

    /// Draws a frame of the animation.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - size: The canvas size.
    ///   - time: Seconds since any fixed moment; `0` draws the flags hanging still.
    static func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        var string = Path()
        string.move(to: CGPoint(x: 0, y: stringY))
        string.addLine(to: CGPoint(x: size.width, y: stringY))
        context.stroke(string, with: .color(Color.token(.crema).opacity(0.8)), lineWidth: 2)

        let step = flagWidth + gap
        let count = max(1, Int((size.width + gap) / step))
        let start = (size.width - CGFloat(count) * step + gap) / 2
        let flagRect = CGRect(x: 0, y: 0, width: flagWidth, height: max(0, size.height - stringY))
        let flag = PapelPicadoFlag.path(in: flagRect)
        for index in 0..<count {
            let phase = time * 2 * .pi / swayPeriod + Double(index) * 0.9
            let angle = time == 0 ? 0 : sin(phase) * swayAngle
            var flagContext = context
            flagContext.translateBy(x: start + CGFloat(index) * step + flagWidth / 2, y: stringY)
            flagContext.rotate(by: .radians(angle))
            flagContext.translateBy(x: -flagWidth / 2, y: 0)
            let color = Color.token(colors[index % colors.count])
            flagContext.fill(flag, with: .color(color), style: FillStyle(eoFill: true))
        }
    }
}

/// One cut-paper flag: a rectangle with a scalloped bottom and cut-outs (a flower and two small diamonds).
/// Filled with the even-odd rule, the cut-outs become holes.
enum PapelPicadoFlag {
    /// The flag's outline and holes.
    /// - Parameter rect: Where to draw it; the top edge hangs from the string.
    /// - Returns: The path.
    static func path(in rect: CGRect) -> Path {
        var path = Path()
        let scallops = 4
        let scallopDepth = rect.height * 0.12
        let bottom = rect.maxY - scallopDepth
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: bottom))
        let scallopWidth = rect.width / CGFloat(scallops)
        for index in (0..<scallops).reversed() {
            let left = rect.minX + CGFloat(index) * scallopWidth
            path.addQuadCurve(
                to: CGPoint(x: left, y: bottom),
                control: CGPoint(x: left + scallopWidth / 2, y: rect.maxY + scallopDepth * 0.6)
            )
        }
        path.closeSubpath()

        // A four-petal flower in the middle and two diamonds above it.
        let center = CGPoint(x: rect.midX, y: rect.minY + (bottom - rect.minY) * 0.58)
        let petal: CGFloat = rect.width * 0.11
        let petalOffsets: [CGPoint] = [
            CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: -1, y: 0),
        ]
        for offset in petalOffsets {
            let petalCenter = CGPoint(x: center.x + offset.x * petal, y: center.y + offset.y * petal)
            path.addEllipse(
                in: CGRect(x: petalCenter.x - petal / 2, y: petalCenter.y - petal / 2, width: petal, height: petal))
        }
        let diamond: CGFloat = rect.width * 0.09
        let diamondY: CGFloat = rect.minY + (bottom - rect.minY) * 0.22
        for side: CGFloat in [-0.25, 0.25] {
            let x = rect.midX + rect.width * side
            path.move(to: CGPoint(x: x, y: diamondY - diamond))
            path.addLine(to: CGPoint(x: x + diamond, y: diamondY))
            path.addLine(to: CGPoint(x: x, y: diamondY + diamond))
            path.addLine(to: CGPoint(x: x - diamond, y: diamondY))
            path.closeSubpath()
        }
        return path
    }
}

#Preview {
    PapelPicadoView()
        .frame(height: 52)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.token(.bgNight))
}
