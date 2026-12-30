import AlebrijeCore
import SwiftUI

/// A splash of paint from the middle of its frame, for a region just painted on Screen 5 (PDF §5 Screen 5:
/// "fills with a satisfying splash animation").
///
/// ```swift
/// canvas.overlay {
///     if let splash {
///         PaintSplash(color: splash.color).id(splash.id)   // a new ID replays it
///             .frame(width: 120, height: 120)
///             .position(splash.location)
///     }
/// }
/// ```
///
/// It plays once for ``duration`` from when it appears: a blob of the paint that grows and fades, with drops
/// flying out. With Reduce Motion it's only the blob fading, without growing or drops (PDF §11). It ignores
/// touches and is hidden from VoiceOver.
struct PaintSplash: View {
    /// How long the splash lasts.
    static let duration: Duration = .milliseconds(400)

    /// The paint's color.
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                PaintSplashDrawing.draw(
                    in: &context, size: size, color: color, elapsed: elapsed, duration: Self.duration,
                    moving: !reduceMotion)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Draws the splash. Kept apart from the view, and free of actor isolation, so `Canvas` can call it however it
/// renders.
private enum PaintSplashDrawing {
    /// How many drops fly out.
    static let dropCount = 8

    /// Draws the splash at `elapsed` seconds. Each drop's angle and size come from its index, so every frame
    /// agrees.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - size: The canvas size.
    ///   - color: The paint's color.
    ///   - elapsed: Seconds since the splash started.
    ///   - duration: How long the splash lasts.
    ///   - moving: `false` with Reduce Motion: the blob only fades.
    static func draw(
        in context: inout GraphicsContext, size: CGSize, color: Color, elapsed: TimeInterval, duration: Duration,
        moving: Bool
    ) {
        let total = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        guard elapsed < total, total > 0 else { return }
        let progress = elapsed / total
        let eased = 1 - (1 - progress) * (1 - progress)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let reach = min(size.width, size.height) / 2

        var blob = context
        blob.opacity = (1 - progress) * 0.85
        let blobRadius = reach * (moving ? 0.25 + 0.45 * eased : 0.5)
        blob.fill(circle(at: center, radius: blobRadius), with: .color(color))
        blob.stroke(
            circle(at: center, radius: blobRadius), with: .color(Color.token(.crema).opacity(0.7)),
            lineWidth: reach * 0.03 + 1)

        guard moving else { return }
        for index in 0..<dropCount {
            let seed = Double(index)
            let angle = seed / Double(dropCount) * 2 * .pi + (seed * 0.618_034).truncatingRemainder(dividingBy: 0.6)
            let distance = reach * (0.3 + 0.65 * eased) * (0.75 + (seed * 0.371).truncatingRemainder(dividingBy: 0.35))
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            let radius = reach * 0.08 * (1 - progress * 0.6) * (index.isMultiple(of: 3) ? 1.4 : 1)
            var drop = context
            drop.opacity = 1 - progress * progress
            drop.fill(circle(at: point, radius: radius), with: .color(color))
        }
    }

    /// A circle.
    /// - Parameters:
    ///   - center: Its center.
    ///   - radius: Its radius.
    /// - Returns: The shape.
    private static func circle(at center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

#Preview {
    Color.token(.bgNight)
        .overlay { PaintSplash(color: Color.token(.rosaMexicano)) }
        .frame(width: 300, height: 300)
}
