/// Where a sticker is drawn on its part, in a given pose.
public struct StickerPlacement: Hashable, Sendable {
    /// Center on the part's artboard.
    public let position: NormalizedPoint
    /// Size multiplier.
    public let scale: Double
    /// Rotation in radians.
    public let rotation: Double

    /// Width and height on the part's artboard: ``Sticker/baseSize`` times ``scale``.
    public var size: Double {
        Sticker.baseSize * scale
    }

    /// Creates a placement.
    /// - Parameters:
    ///   - position: Center on the part's artboard.
    ///   - scale: Size multiplier.
    ///   - rotation: Rotation in radians.
    public init(position: NormalizedPoint, scale: Double, rotation: Double) {
        self.position = position
        self.scale = scale
        self.rotation = rotation
    }
}

/// Carries stickers from the De pie pose, where they are placed and stored, into the other poses
/// (PDF §6 "Poses").
///
/// Body art differs per pose, so a body sticker is moved, scaled and turned by the pose's `decalTransform`
/// to stay on the torso. Heads, wings and tails use the same art in every pose and move as a whole, so
/// their stickers need no mapping.
public enum StickerPoseMapper {
    /// Where to draw a sticker on its part in `pose`.
    /// - Parameters:
    ///   - sticker: A placed sticker, stored in the De pie pose.
    ///   - pose: The pose being drawn.
    ///   - body: The alebrije's body.
    /// - Returns: The placement on the sticker's part artboard.
    public static func placement(of sticker: Sticker, pose: Pose, body: PartDefinition) -> StickerPlacement {
        guard sticker.part == .body, let decal = body.variants?[pose]?.decalTransform else {
            return StickerPlacement(position: sticker.position, scale: sticker.scale, rotation: sticker.rotation)
        }
        return StickerPlacement(
            position: decal.applying(to: sticker.position),
            scale: sticker.scale * decal.scale,
            rotation: sticker.rotation + decal.rotation
        )
    }
}
