import AlebrijeCore
import SwiftUI

/// One part of an alebrije (head, body, wings or tail) on its own square artboard, with its decoration.
///
/// `AlebrijeView` places each part with its `CreatureLayout` transform; this view only draws, bottom to top
/// (PDF §6 "Draw order for one part"):
///
/// 1. each region's **fill color**, cut out by the region's mask (no color → white);
/// 2. the region's **pattern**: the tile tinted with the pattern color (no color → white), repeated every 1/8
///    of the artboard, cut out by the same mask;
/// 3. the region's **shine** (``Shine``), drawn in code and cut out by the same mask;
/// 4. **shading**, multiplied at 20% opacity;
/// 5. **line art**;
/// 6. the part's **stickers** (``StickerLayer``).
///
/// A missing image skips its layer (`ArtLibrary` reports it once).
///
/// Shine moves only while it can be seen and should: `animated` is on, Reduce Motion is off, the part has a
/// shined region and the view is on screen (between `onAppear` and `onDisappear`). Otherwise the
/// `TimelineView` is paused and shine shows its still frame.
struct PartView: View {
    /// The pattern tile's size as a fraction of the artboard (SPEC-rendering §9: 1/8).
    static let patternTileFraction: CGFloat = 1 / 8
    /// The shading layer's opacity (PDF §6: "multiply, 20%").
    static let shadingOpacity: Double = 0.2

    /// The part to draw.
    let part: PartDefinition
    /// The pose; picks a body's art.
    let pose: Pose
    /// Decoration per region name. A region without an entry is white.
    let styles: [String: RegionStyle]
    /// The part's stickers (already filtered to this part).
    let stickers: [Sticker]
    /// The alebrije's body part, which maps body stickers between poses.
    let bodyPart: PartDefinition
    /// Where colors come from.
    let catalog: Catalog
    /// Whether shine may move.
    var animated = true
    /// Where images come from.
    var art: ArtLibrary = .app

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOnScreen = false

    private var shineMoves: Bool {
        animated && !reduceMotion && isOnScreen && styles.values.contains { $0.shineID != nil }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !shineMoves)) { timeline in
            let time = shineMoves ? timeline.date.timeIntervalSinceReferenceDate : nil
            canvas(time: time)
        }
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
    }

    private func canvas(time: Double?) -> some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let artboard = CGRect(x: 0, y: 0, width: side, height: side)
            let asset = part.asset(for: pose)
            for region in part.regions {
                drawRegion(region, asset: asset, in: context, artboard: artboard, time: time)
            }
            if let shading = art.image(AssetNames.shading(asset)) {
                var shadingContext = context
                shadingContext.blendMode = .multiply
                shadingContext.opacity = Self.shadingOpacity
                shadingContext.draw(shading.resizable(), in: artboard)
            }
            if let line = art.image(AssetNames.lineArt(asset)) {
                context.draw(line.resizable(), in: artboard)
            }
            StickerLayer.draw(stickers, pose: pose, body: bodyPart, in: context, side: side, art: art)
        }
    }

    /// Fill, pattern and shine of one region, cut out by its mask in a layer of their own.
    private func drawRegion(
        _ region: String, asset: String, in context: GraphicsContext, artboard: CGRect, time: Double?
    ) {
        guard let mask = art.image(AssetNames.mask(asset, region: region)) else { return }
        let style = styles[region] ?? RegionStyle()
        let fill = color(style.colorID)
        let pattern = style.patternID.flatMap { art.image($0) }
        context.drawLayer { layer in
            layer.fill(Path(artboard), with: .color(fill))
            if let pattern {
                var tile = layer.resolve(pattern.renderingMode(.template))
                tile.shading = .color(color(style.patternColorID))
                let tileSide = artboard.width * Self.patternTileFraction
                let count = Int((1 / Self.patternTileFraction).rounded())
                for row in 0..<count {
                    for column in 0..<count {
                        let origin = CGPoint(x: CGFloat(column) * tileSide, y: CGFloat(row) * tileSide)
                        layer.draw(tile, in: CGRect(origin: origin, size: CGSize(width: tileSide, height: tileSide)))
                    }
                }
            }
            if let shine = style.shineID {
                Shine.draw(shine, in: layer, artboard: artboard, time: time)
            }
            // Keep only what lies under the mask's opaque pixels.
            layer.blendMode = .destinationIn
            layer.draw(mask.resizable(), in: artboard)
        }
    }

    /// A catalog color, or white for `nil` or an ID the catalog doesn't have.
    private func color(_ id: String?) -> Color {
        id.flatMap(catalog.color).map { Color.content($0.rgba) } ?? .unpainted
    }
}
