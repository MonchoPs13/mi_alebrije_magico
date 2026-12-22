import AlebrijeCore
import SwiftUI

/// Draws a part's stickers (Flores) on top of it, the last layer of a part (PDF §6 "Draw order for one part").
///
/// Stickers are stored in the De pie pose on their part's artboard. `StickerPoseMapper` (core) moves body
/// stickers with the pose's `decalTransform` so they stay on the torso; head, wings and tail stickers move with
/// their part as a whole. At scale 1 a sticker is ``Sticker/baseSize`` of the artboard wide.
enum StickerLayer {
    /// Draws stickers into a part's canvas.
    /// - Parameters:
    ///   - stickers: The part's stickers, in the order they were placed (later ones on top).
    ///   - pose: The pose being drawn.
    ///   - body: The alebrije's body, whose variant maps body stickers.
    ///   - context: The part's canvas, whose size is the part's artboard.
    ///   - side: The artboard's size in points.
    ///   - art: Where the sticker images come from.
    static func draw(
        _ stickers: [Sticker],
        pose: Pose,
        body: PartDefinition,
        in context: GraphicsContext,
        side: CGFloat,
        art: ArtLibrary
    ) {
        for sticker in stickers {
            guard let image = art.image(sticker.stickerID) else { continue }
            let placement = StickerPoseMapper.placement(of: sticker, pose: pose, body: body)
            let size = placement.size * side
            let center = placement.position.cgPoint(side: side)
            var stickerContext = context
            stickerContext.translateBy(x: center.x, y: center.y)
            stickerContext.rotate(by: .radians(placement.rotation))
            stickerContext.draw(image, in: CGRect(x: -size / 2, y: -size / 2, width: size, height: size))
        }
    }
}
