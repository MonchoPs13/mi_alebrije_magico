import Foundation

/// One layer of a part's art that hit-testing reads.
public enum MaskLayer: Hashable, Sendable {
    /// A paintable region's mask, e.g. `"belly"` (`AssetNames.mask`).
    case region(String)
    /// The part's line art (`AssetNames.lineArt`): the dark outline drawn over every region.
    case lineArt
}

/// Finds the painted region under a finger (PDF §6 "On tap…").
///
/// It walks the parts from the one drawn last (on top) to the one drawn first, moves the touch into each part's
/// own artboard with ``CreatureLayout/pointInPart(_:slot:)``, and returns the first region whose mask is above
/// 0.5 there.
///
/// One addition to the PDF rule: children often hit the thick outline between two regions instead of a region
/// itself. When the part's line art is opaque at the touch and no region is, the region found nearest to the
/// touch (within ``outlineSearchRadius`` mask pixels) wins. A touch on the outline with no region nearby stops
/// the search there, because the outline hides whatever is below it.
///
/// ```swift
/// let key = RegionHitTester.region(at: touch, in: alebrije, pose: .sitting) { asset, layer in
///     maskCache.mask(asset: asset, layer: layer)
/// }
/// // key == RegionKey(part: .body, region: "belly")
/// ```
public enum RegionHitTester {
    /// A region counts when its mask is above this (PDF §6).
    public static let threshold = 0.5
    /// How far, in mask pixels, a touch on the outline looks for a region (3 px of a 256 px mask ≈ 1.2% of the
    /// artboard, about the width of the outline).
    public static let outlineSearchRadius = 3

    /// The region under a point.
    /// - Parameters:
    ///   - point: The touch, in the creature's artboard (0…1, y down); the view converts it from its own size.
    ///   - alebrije: The creature as drawn.
    ///   - pose: The pose it's drawn in.
    ///   - mask: The mask of one layer of one asset (`Part.asset(for:)`), or `nil` when it isn't available;
    ///     a part with no masks is skipped.
    /// - Returns: The region, or `nil` for empty space or a bare outline.
    public static func region(
        at point: NormalizedPoint,
        in alebrije: ResolvedAlebrije,
        pose: Pose,
        mask: (_ asset: String, _ layer: MaskLayer) -> AlphaMask?
    ) -> RegionKey? {
        let layout = CreatureLayout(alebrije, pose: pose)
        for slot in layout.hitTestOrder {
            guard let part = alebrije.part(for: slot), let local = layout.pointInPart(point, slot: slot) else {
                continue
            }
            let asset = part.asset(for: pose)
            let regions = part.regions.compactMap { name in mask(asset, .region(name)).map { (name, $0) } }
            if let hit = regions.first(where: { $0.1.alpha(at: local) > threshold }) {
                return RegionKey(part: slot, region: hit.0)
            }
            guard let line = mask(asset, .lineArt), line.alpha(at: local) > threshold else { continue }
            guard let nearest = nearestRegion(to: local, line: line, regions: regions) else { return nil }
            return RegionKey(part: slot, region: nearest)
        }
        return nil
    }

    /// The region closest to a point on the outline, searching rings of mask pixels outward.
    private static func nearestRegion(
        to point: NormalizedPoint,
        line: AlphaMask,
        regions: [(String, AlphaMask)]
    ) -> String? {
        guard let (column, row) = line.pixel(containing: point) else { return nil }
        for (dx, dy) in ringOffsets {
            let probe = NormalizedPoint(
                x: (Double(column + dx) + 0.5) / Double(line.width),
                y: (Double(row + dy) + 0.5) / Double(line.height)
            )
            if let hit = regions.first(where: { $0.1.alpha(at: probe) > threshold }) {
                return hit.0
            }
        }
        return nil
    }

    /// Pixel offsets within ``outlineSearchRadius``, nearest first; ties go top to bottom, then left to right, so
    /// the answer never depends on dictionary or set order.
    private static let ringOffsets: [(Int, Int)] = {
        let radius = outlineSearchRadius
        var offsets: [(dx: Int, dy: Int, distance: Int)] = []
        for dy in -radius...radius {
            for dx in -radius...radius {
                let distance: Int = dx * dx + dy * dy
                if distance > 0 && distance <= radius * radius {
                    offsets.append((dx: dx, dy: dy, distance: distance))
                }
            }
        }
        // The loops already go top to bottom, then left to right; a stable sort keeps that order within a ring.
        let sorted = offsets.enumerated().sorted { first, second in
            if first.element.distance != second.element.distance {
                return first.element.distance < second.element.distance
            }
            return first.offset < second.offset
        }
        return sorted.map { ($0.element.dx, $0.element.dy) }
    }()
}
