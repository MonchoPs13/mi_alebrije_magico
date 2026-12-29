import Foundation

/// Finds the part under a point, for stickers: "each sticker belongs to the part under its center point"
/// (PDF §5 Screen 5).
///
/// Like ``RegionHitTester`` it walks the parts from the top one down and moves the point into each part's own
/// artboard. A part counts when any of its region masks, or its line art, is above
/// ``RegionHitTester/threshold`` there, so a sticker dropped on an outline still lands on that part.
///
/// ```swift
/// let part = PartFinder.part(at: center, in: alebrije) { asset, layer in maskCache.mask(asset: asset, layer: layer) }
/// // part == .body, or nil off the creature
/// ```
public enum PartFinder {
    /// The part under a point.
    /// - Parameters:
    ///   - point: A point on the creature's artboard (0…1, y down).
    ///   - alebrije: The creature as drawn.
    ///   - pose: The pose it's drawn in; Screen 5 uses De pie.
    ///   - mask: The mask of one layer of one asset, or `nil` when it isn't available.
    /// - Returns: The part, or `nil` off the creature.
    public static func part(
        at point: NormalizedPoint,
        in alebrije: ResolvedAlebrije,
        pose: Pose = .standing,
        mask: (_ asset: String, _ layer: MaskLayer) -> AlphaMask?
    ) -> PartSlot? {
        let layout = CreatureLayout(alebrije, pose: pose)
        for slot in layout.hitTestOrder {
            guard let part = alebrije.part(for: slot), let local = layout.pointInPart(point, slot: slot) else {
                continue
            }
            let asset = part.asset(for: pose)
            let layers = part.regions.map(MaskLayer.region) + [.lineArt]
            let covered = layers.contains { layer in
                (mask(asset, layer)?.alpha(at: local) ?? 0) > RegionHitTester.threshold
            }
            if covered { return slot }
        }
        return nil
    }
}
