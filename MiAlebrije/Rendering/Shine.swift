import AlebrijeCore
import SwiftUI

/// The three Brillo effects, drawn in code into a region's layer before it is cut out by the region's mask
/// (PDF §5 Screen 5 "Brillo"; SPEC-rendering §2.4). The catalog lists only their IDs.
///
/// | ID | Moving | Still frame (Reduce Motion, thumbnails, photos) |
/// |---|---|---|
/// | `gold` | A gold gradient with a light band sweeping across every 2.5 s | The band in the middle |
/// | `rainbow` | A soft rainbow gradient slowly turning | The gradient at its start angle |
/// | `stars` | Small white four-point stars fading in and out at fixed spots | All stars at full size |
///
/// `time` is seconds on any steady clock, or `nil` for the still frame. ``PartView`` decides when shine moves.
enum Shine {
    /// Seconds for the gold band to cross the artboard once.
    static let goldSweepPeriod = 2.5
    /// Seconds for the rainbow to turn once.
    static let rainbowTurnPeriod = 12.0
    /// Seconds for a star to fade out and back in.
    static let starTwinklePeriod = 1.8
    /// The rainbow's opacity over the fill, so the region's color still shows a little.
    static let rainbowOpacity = 0.8
    /// The star spots repeat in tiles this fraction of the artboard wide, so even a small region gets some.
    static let starTileFraction: CGFloat = 1 / 4
    /// A star's outer radius as a fraction of the artboard.
    static let starRadius: CGFloat = 0.014
    /// 12 star spots in a tile (0…1), with a phase so they don't twinkle together.
    static let starSpots: [(x: CGFloat, y: CGFloat, phase: Double)] = [
        (0.12, 0.18, 0.00), (0.45, 0.08, 0.35), (0.80, 0.22, 0.70), (0.30, 0.40, 0.15),
        (0.65, 0.45, 0.55), (0.92, 0.55, 0.90), (0.10, 0.62, 0.45), (0.42, 0.72, 0.80),
        (0.75, 0.80, 0.25), (0.22, 0.92, 0.60), (0.55, 0.95, 0.05), (0.88, 0.95, 0.40),
    ]

    /// Draws an effect over the whole artboard; the caller masks it to the region.
    /// - Parameters:
    ///   - id: `gold`, `rainbow` or `stars`. Any other ID draws nothing.
    ///   - context: The region's layer.
    ///   - artboard: The part's artboard in the layer.
    ///   - time: Seconds on a steady clock, or `nil` for the still frame.
    static func draw(_ id: String, in context: GraphicsContext, artboard: CGRect, time: Double?) {
        switch id {
        case "gold": drawGold(in: context, artboard: artboard, time: time)
        case "rainbow": drawRainbow(in: context, artboard: artboard, time: time)
        case "stars": drawStars(in: context, artboard: artboard, time: time)
        default: break
        }
    }

    private static func drawGold(in context: GraphicsContext, artboard: CGRect, time: Double?) {
        let light = Color.token(.shineGoldLight)
        let dark = Color.token(.shineGoldDark)
        let topLeft = CGPoint(x: artboard.minX, y: artboard.minY)
        let bottomRight = CGPoint(x: artboard.maxX, y: artboard.maxY)
        // Bands of light and dark gold every quarter of the diagonal: metal, not a flat color.
        context.fill(
            Path(artboard),
            with: .linearGradient(
                Gradient(colors: [light, dark, light, dark, light]), startPoint: topLeft, endPoint: bottomRight))

        // The shine band crosses from beyond the top-left corner to beyond the bottom-right one.
        let progress = time.map { ($0 / goldSweepPeriod).truncatingRemainder(dividingBy: 1) } ?? 0.5
        let center = -0.25 + 1.5 * progress
        let halfWidth = 0.08
        func diagonal(_ fraction: Double) -> CGPoint {
            CGPoint(x: artboard.minX + fraction * artboard.width, y: artboard.minY + fraction * artboard.height)
        }
        let band = Gradient(colors: [light.opacity(0), Color.token(.shineStar).opacity(0.7), light.opacity(0)])
        context.fill(
            Path(artboard),
            with: .linearGradient(
                band, startPoint: diagonal(center - halfWidth), endPoint: diagonal(center + halfWidth)))
    }

    private static func drawRainbow(in context: GraphicsContext, artboard: CGRect, time: Double?) {
        let colors: [ColorToken] = [.rosaMexicano, .marigold, .verdeAvanzar, .turquesa, .azulFotos, .moradoJugar]
        let angle = time.map { 2 * Double.pi * ($0 / rainbowTurnPeriod).truncatingRemainder(dividingBy: 1) } ?? 0
        let radius = artboard.width / 2
        let center = CGPoint(x: artboard.midX, y: artboard.midY)
        let offset = CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
        var rainbow = context
        rainbow.opacity = rainbowOpacity
        rainbow.fill(
            Path(artboard),
            with: .linearGradient(
                Gradient(colors: colors.map { Color.token($0) }),
                startPoint: CGPoint(x: center.x - offset.width, y: center.y - offset.height),
                endPoint: CGPoint(x: center.x + offset.width, y: center.y + offset.height)))
    }

    private static func drawStars(in context: GraphicsContext, artboard: CGRect, time: Double?) {
        let tile = artboard.width * starTileFraction
        let tiles = Int((1 / starTileFraction).rounded())
        let star = Color.token(.shineStar)
        for row in 0..<tiles {
            for column in 0..<tiles {
                for spot in starSpots {
                    // 1 when fully shown; between 0.2 and 1 while twinkling.
                    let size = time.map { 0.6 + 0.4 * sin(2 * .pi * ($0 / starTwinklePeriod + spot.phase)) } ?? 1
                    let center = CGPoint(
                        x: artboard.minX + (CGFloat(column) + spot.x) * tile,
                        y: artboard.minY + (CGFloat(row) + spot.y) * tile)
                    var starContext = context
                    starContext.opacity = size
                    starContext.fill(
                        fourPointStar(center: center, radius: artboard.width * starRadius * size), with: .color(star))
                }
            }
        }
    }

    /// A four-point star: long points up, down and sideways, pinched in between.
    private static func fourPointStar(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        for index in 0..<8 {
            let angle = Double(index) * .pi / 4 - .pi / 2
            let distance = index.isMultiple(of: 2) ? radius : radius * 0.35
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
