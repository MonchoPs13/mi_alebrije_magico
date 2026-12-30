import Foundation

/// Where a sticker sits on the canvas: the whole creature's artboard (0…1, y down), as Screen 5 draws it.
public struct CanvasPlacement: Hashable, Sendable {
    /// Center on the canvas.
    public var center: NormalizedPoint
    /// Width and height, as a fraction of the canvas.
    public var size: Double
    /// Rotation in radians. Positive turns clockwise on screen.
    public var rotation: Double

    /// Creates a placement.
    /// - Parameters:
    ///   - center: Center on the canvas.
    ///   - size: Width and height, as a fraction of the canvas.
    ///   - rotation: Rotation in radians.
    public init(center: NormalizedPoint, size: Double, rotation: Double) {
        self.center = center
        self.size = size
        self.rotation = rotation
    }
}

/// Converts stickers between the canvas, where a finger moves them, and their part's own artboard, where they
/// are stored (PDF §5 Screen 5 "Stickers", §6).
///
/// A stored ``Sticker`` is relative to its part, so it follows the part in every pose. Screen 5 draws the
/// creature De pie and lets the child drag, pinch and turn stickers there; this type moves a sticker onto the
/// canvas with the part's ``CreatureLayout`` transform, and a finished gesture back onto a part.
///
/// ```swift
/// let canvas = StickerCanvas(alebrije)
/// let shown = canvas.placement(of: sticker)!           // draw it here
/// let moved = canvas.adjusted(shown, part: .body, translation: drag, magnification: 1.5, angle: 0.3)
/// let stored = canvas.sticker(moved, on: .body, id: sticker.id, stickerID: sticker.stickerID)!
/// ```
public struct StickerCanvas: Hashable, Sendable {
    /// The layout the canvas shows.
    public let layout: CreatureLayout

    /// A canvas for an alebrije in the De pie pose, where stickers are placed and stored.
    /// - Parameter alebrije: The creature as drawn.
    public init(_ alebrije: ResolvedAlebrije) {
        self.init(layout: CreatureLayout(alebrije, pose: .standing))
    }

    /// A canvas for any layout; tests use poses whose parts are turned.
    /// - Parameter layout: The layout the canvas shows.
    public init(layout: CreatureLayout) {
        self.layout = layout
    }

    /// Where a stored sticker shows on the canvas.
    /// - Parameter sticker: A placed sticker.
    /// - Returns: Its placement, or `nil` when its part isn't on the creature ("Sin alas").
    public func placement(of sticker: Sticker) -> CanvasPlacement? {
        guard let transform = layout.transform(for: sticker.part) else { return nil }
        return CanvasPlacement(
            center: transform.applying(to: sticker.position),
            size: Sticker.baseSize * sticker.scale * transform.scale,
            rotation: sticker.rotation + transform.rotation
        )
    }

    /// A new sticker dropped on the canvas: centered on the drop, upright, and at scale 1 on its part.
    ///
    /// ```swift
    /// let stored = canvas.newSticker("sticker_cempasuchil", at: drop, on: .head)   // on the head's artboard
    /// ```
    /// - Parameters:
    ///   - stickerID: The sticker art's catalog ID.
    ///   - center: Where it was dropped, on the canvas.
    ///   - part: The part under the drop (``PartFinder``).
    ///   - id: The placed sticker's identity; a new one by default.
    /// - Returns: The sticker, or `nil` when the part isn't on the creature.
    public func newSticker(_ stickerID: String, at center: NormalizedPoint, on part: PartSlot, id: UUID = UUID())
        -> Sticker?
    {
        guard let transform = layout.transform(for: part) else { return nil }
        let placement = CanvasPlacement(center: center, size: Sticker.baseSize * transform.scale, rotation: 0)
        return sticker(placement, on: part, id: id, stickerID: stickerID)
    }

    /// The sticker a placement on the canvas makes when it's attached to a part.
    /// - Parameters:
    ///   - placement: Where the sticker shows on the canvas.
    ///   - part: The part to attach it to, usually the one under its center (``PartFinder``).
    ///   - id: The placed sticker's identity (keep it when a sticker moves).
    ///   - stickerID: The sticker art's catalog ID.
    /// - Returns: The sticker, its scale clamped to ``Sticker/scaleRange``, or `nil` when the part isn't on the
    ///   creature.
    public func sticker(_ placement: CanvasPlacement, on part: PartSlot, id: UUID, stickerID: String) -> Sticker? {
        guard let transform = layout.transform(for: part), let inverse = transform.inverted() else { return nil }
        return Sticker(
            id: id,
            stickerID: stickerID,
            part: part,
            position: inverse.applying(to: placement.center),
            scale: placement.size / (Sticker.baseSize * transform.scale),
            rotation: placement.rotation - transform.rotation
        )
    }

    /// A placement changed by a gesture in progress: moved, resized and turned, with the size kept within
    /// what the part allows (0.5× to 2× of ``Sticker/baseSize``).
    /// - Parameters:
    ///   - placement: Where the sticker was when the gesture began.
    ///   - part: The part the sticker belongs to, for its size limits.
    ///   - translation: How far the finger moved, as a fraction of the canvas.
    ///   - magnification: The pinch factor; 1 keeps the size.
    ///   - angle: The two-finger turn, in radians.
    /// - Returns: The new placement.
    public func adjusted(
        _ placement: CanvasPlacement,
        part: PartSlot,
        translation: NormalizedPoint,
        magnification: Double,
        angle: Double
    ) -> CanvasPlacement {
        let range = sizeRange(for: part)
        let factor = magnification.isFinite && magnification > 0 ? magnification : 1
        return CanvasPlacement(
            center: placement.center + translation,
            size: min(max(placement.size * factor, range.lowerBound), range.upperBound),
            rotation: placement.rotation + (angle.isFinite ? angle : 0)
        )
    }

    /// The smallest and largest size a sticker on a part can have on the canvas.
    /// - Parameter part: The part.
    /// - Returns: The range; parts that aren't present use the unscaled range.
    public func sizeRange(for part: PartSlot) -> ClosedRange<Double> {
        let scale = layout.transform(for: part)?.scale ?? 1
        let base = Sticker.baseSize * scale
        return (base * Sticker.scaleRange.lowerBound)...(base * Sticker.scaleRange.upperBound)
    }
}
