import AlebrijeCore
import SwiftUI

/// A quick puff of sparkles from the middle of its frame, for "something just changed here": a part swapped on
/// Screen 4 (PDF §5 Screen 4: "a sparkle poof"), and later a sticker placed.
///
/// ```swift
/// AlebrijeView(config: draft.config, pose: .standing)
///     .overlay { if let poof { SparklePoof().id(poof) } }   // a new ID replays it
/// ```
///
/// It plays once for ``duration`` from when it appears; the screen removes it afterwards. It ignores touches
/// and is hidden from VoiceOver. With Reduce Motion it draws nothing (PDF §11); the sound and haptic still tell
/// the child something happened.
struct SparklePoof: View {
    /// How long the puff lasts.
    static let duration: Duration = .milliseconds(400)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation) { timeline in
                let elapsed = timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    SparklePoofDrawing.draw(in: &context, size: size, elapsed: elapsed, duration: Self.duration)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Draws the puff. Kept apart from the view, and free of actor isolation, so `Canvas` can call it however it
/// renders.
private enum SparklePoofDrawing {
    /// How many sparkles fly out.
    static let sparkleCount = 12

    /// Draws the puff at `elapsed` seconds: a soft ring that grows and fades, and sparkles that fly outward,
    /// spin and shrink. Each sparkle's angle and size come from its index, so every frame agrees.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - size: The canvas size.
    ///   - elapsed: Seconds since the puff started.
    ///   - duration: How long the puff lasts.
    static func draw(in context: inout GraphicsContext, size: CGSize, elapsed: TimeInterval, duration: Duration) {
        let total = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        guard elapsed < total, total > 0 else { return }
        let progress = elapsed / total
        let eased = 1 - (1 - progress) * (1 - progress)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let reach = min(size.width, size.height) / 2

        var ring = context
        ring.opacity = (1 - progress) * 0.6
        let ringRadius = reach * (0.2 + 0.6 * eased)
        ring.stroke(
            Path(
                ellipseIn: CGRect(
                    x: center.x - ringRadius, y: center.y - ringRadius,
                    width: ringRadius * 2, height: ringRadius * 2)),
            with: .color(Color.token(.crema)), lineWidth: reach * 0.04 * (1 - progress) + 1)

        for index in 0..<sparkleCount {
            let seed = Double(index)
            let angle = seed / Double(sparkleCount) * 2 * .pi + (seed * 0.618_034).truncatingRemainder(dividingBy: 0.5)
            let distance = reach * (0.25 + 0.6 * eased) * (0.8 + (seed * 0.371).truncatingRemainder(dividingBy: 0.4))
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            let radius = reach * 0.09 * (1 - progress * 0.7) * (index.isMultiple(of: 3) ? 1.3 : 1)
            var sparkle = context
            sparkle.opacity = 1 - progress * progress
            sparkle.translateBy(x: point.x, y: point.y)
            sparkle.rotate(by: .radians(progress * 2 + seed))
            let color: ColorToken = index.isMultiple(of: 2) ? .marigold : .crema
            sparkle.fill(star(radius: radius), with: .color(Color.token(color)))
        }
    }

    /// A four-pointed sparkle centered on the origin.
    /// - Parameter radius: From the center to a point.
    /// - Returns: The shape.
    private static func star(radius: CGFloat) -> Path {
        let waist = radius * 0.3
        var path = Path()
        for point in 0..<8 {
            let angle = Double(point) * .pi / 4 - .pi / 2
            let length = point.isMultiple(of: 2) ? radius : waist
            let vertex = CGPoint(x: cos(angle) * length, y: sin(angle) * length)
            if point == 0 { path.move(to: vertex) } else { path.addLine(to: vertex) }
        }
        path.closeSubpath()
        return path
    }
}

#Preview {
    Color.token(.bgNight)
        .overlay { SparklePoof() }
        .frame(width: 300, height: 300)
}
