import AlebrijeCore
import Foundation

/// Where Screen 5's stickers land (PDF §5 Screen 5 "Stickers", SPEC-decorator §2.5): the core's rules with the
/// app's masks.
///
/// Every sticker belongs to the part under its center (`PartFinder`). Positions here are on the canvas, the
/// creature's artboard De pie (0…1, y down).
enum StickerPlacement {
    /// A sticker tapped in the tray: on the body, at the center of its drawing.
    /// - Parameters:
    ///   - stickerID: The sticker art's catalog ID.
    ///   - alebrije: The creature on the canvas.
    ///   - masks: Where masks come from.
    /// - Returns: The new sticker, at scale 1 and upright.
    static func tapped(_ stickerID: String, on alebrije: ResolvedAlebrije, masks: MaskCache = .shared) -> Sticker {
        let bounds = masks.visibleBounds(asset: alebrije.body.asset(for: .standing))
        return Sticker(stickerID: stickerID, part: .body, position: DecorationRules.dropPoint(bodyBounds: bounds))
    }

    /// A sticker dragged from the tray and dropped on the canvas.
    /// - Parameters:
    ///   - stickerID: The sticker art's catalog ID.
    ///   - point: The drop, on the canvas.
    ///   - alebrije: The creature on the canvas.
    ///   - masks: Where masks come from.
    /// - Returns: The new sticker on the part under the drop, or `nil` off the creature (it flies back).
    static func dropped(
        _ stickerID: String, at point: NormalizedPoint, on alebrije: ResolvedAlebrije, masks: MaskCache = .shared
    ) -> Sticker? {
        guard let part = part(at: point, on: alebrije, masks: masks) else { return nil }
        return StickerCanvas(alebrije).newSticker(stickerID, at: point, on: part)
    }

    /// A placed sticker after a gesture: on the part under its new center.
    /// - Parameters:
    ///   - sticker: The sticker before the gesture.
    ///   - placement: Where the gesture left it on the canvas.
    ///   - alebrije: The creature on the canvas.
    ///   - masks: Where masks come from.
    /// - Returns: The moved sticker, keeping its identity, or `nil` off the creature (it goes back).
    static func moved(
        _ sticker: Sticker, to placement: CanvasPlacement, on alebrije: ResolvedAlebrije, masks: MaskCache = .shared
    ) -> Sticker? {
        guard let part = part(at: placement.center, on: alebrije, masks: masks) else { return nil }
        return StickerCanvas(alebrije).sticker(placement, on: part, id: sticker.id, stickerID: sticker.stickerID)
    }

    private static func part(at point: NormalizedPoint, on alebrije: ResolvedAlebrije, masks: MaskCache) -> PartSlot? {
        PartFinder.part(at: point, in: alebrije) { asset, layer in masks.mask(asset: asset, layer: layer) }
    }
}
