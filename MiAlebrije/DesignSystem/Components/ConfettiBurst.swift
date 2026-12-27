import AlebrijeCore
import SwiftUI

/// A short burst of falling confetti in the papel picado colors, for celebrations such as a new profile (PDF §5
/// Screen 2) or a saved alebrije.
///
/// ```swift
/// SomeScreen()
///     .overlay { if celebrating { ConfettiBurst() } }
/// ```
///
/// It plays once for ``duration`` from when it appears, ignores touches and is hidden from VoiceOver. With
/// Reduce Motion it draws nothing (PDF §11).
struct ConfettiBurst: View {
    /// How long the confetti falls.
    static let duration: Duration = .milliseconds(1500)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation) { timeline in
                let elapsed = timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    ConfettiDrawing.draw(in: &context, size: size, elapsed: elapsed, duration: Self.duration)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Draws the confetti. Kept apart from the view, and free of actor isolation, so `Canvas` can call it however it
/// renders.
private enum ConfettiDrawing {
    /// How many pieces fall.
    static let pieceCount = 60

    /// Draws every piece at `elapsed` seconds. Each piece's start, speed and spin come from its index, so the
    /// burst looks random but is the same every frame.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - size: The canvas size.
    ///   - elapsed: Seconds since the burst started.
    ///   - duration: How long the burst lasts.
    static func draw(in context: inout GraphicsContext, size: CGSize, elapsed: TimeInterval, duration: Duration) {
        let total = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        guard elapsed < total else { return }
        let fade = min(1, (total - elapsed) / 0.4)
        for index in 0..<pieceCount {
            let seed = Double(index)
            let column = (seed * 0.618_034).truncatingRemainder(dividingBy: 1)
            let speed = 0.6 + (seed * 0.371).truncatingRemainder(dividingBy: 0.6)
            let drift = sin(elapsed * 3 + seed) * 18
            let x = column * size.width + drift
            let y = -20 + elapsed / total * size.height * speed * 1.4
            let color = PapelPicadoDrawing.colors[index % PapelPicadoDrawing.colors.count]
            var piece = context
            piece.opacity = fade
            piece.translateBy(x: x, y: y)
            piece.rotate(by: .radians(elapsed * (4 + seed.truncatingRemainder(dividingBy: 5))))
            piece.fill(
                Path(CGRect(x: -5, y: -3, width: 10, height: 6)), with: .color(Color.token(color)))
        }
    }
}

#Preview {
    Color.token(.bgNight)
        .overlay { ConfettiBurst() }
        .ignoresSafeArea()
}
