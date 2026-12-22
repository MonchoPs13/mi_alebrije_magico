import Foundation
import Testing

@testable import AlebrijeCore

/// Masks drawn from rectangles, keyed by asset and layer, like the app's mask cache.
struct MaskSet {
    var masks: [String: AlphaMask] = [:]

    subscript(asset: String, layer: MaskLayer) -> AlphaMask? {
        get { masks[Self.key(asset, layer)] }
        set { masks[Self.key(asset, layer)] = newValue }
    }

    private static func key(_ asset: String, _ layer: MaskLayer) -> String {
        switch layer {
        case .region(let name): "\(asset)|\(name)"
        case .lineArt: "\(asset)|line"
        }
    }
}

@Suite("RegionHitTester")
struct RegionHitTesterTests {
    let catalog: Catalog

    init() throws {
        catalog = try CatalogFixture.sample()
    }

    func resolved(body: String = "body_felino", wings: String? = "wings_monarca") -> ResolvedAlebrije {
        catalog.resolve(AlebrijeConfig(headID: "head_jaguar", bodyID: body, wingsID: wings, tailID: "tail_dragon"))
    }

    func hit(
        _ point: NormalizedPoint,
        _ masks: MaskSet,
        body: String = "body_felino",
        wings: String? = "wings_monarca",
        pose: Pose = .standing
    ) -> RegionKey? {
        RegionHitTester.region(at: point, in: resolved(body: body, wings: wings), pose: pose) { masks[$0, $1] }
    }

    // Body (creature artboard): a base rectangle with a belly inside it.
    static let bodyRect = TestRect(minX: 0.1, minY: 0.2, maxX: 0.8, maxY: 0.8)
    static let belly = TestRect(minX: 0.4, minY: 0.5, maxX: 0.6, maxY: 0.7)

    /// Body masks for every pose's art of `body`, plus a head and a tail in their own artboards.
    func standardMasks(body: String = "body_felino") -> MaskSet {
        var masks = MaskSet()
        for pose in Pose.allCases {
            let asset = catalog.part(body)!.asset(for: pose)
            masks[asset, .region("base")] = .shape { Self.bodyRect.contains($0) && !Self.belly.contains($0) }
            masks[asset, .region("belly")] = .shape { Self.belly.contains($0) }
        }
        // Head: attach (0.5, 0.9); a block just above the attach point.
        masks["head_jaguar", .region("base")] = .shape {
            TestRect(minX: 0.3, minY: 0.6, maxX: 0.7, maxY: 1).contains($0)
        }
        // Tail: attach (0.9, 0.5); a block around the attach point.
        masks["tail_dragon", .region("base")] = .shape {
            TestRect(minX: 0.8, minY: 0.4, maxX: 1, maxY: 0.6).contains($0)
        }
        return masks
    }

    @Test("A region is found where its mask is opaque", arguments: Pose.allCases)
    func findsRegion(pose: Pose) {
        let masks = standardMasks()
        #expect(hit(NormalizedPoint(x: 0.5, y: 0.6), masks, pose: pose) == RegionKey(part: .body, region: "belly"))
        #expect(hit(NormalizedPoint(x: 0.3, y: 0.7), masks, pose: pose) == RegionKey(part: .body, region: "base"))
    }

    @Test("Empty space gives nothing")
    func emptySpace() {
        #expect(hit(NormalizedPoint(x: 0.95, y: 0.95), standardMasks()) == nil)
        #expect(hit(NormalizedPoint(x: -0.5, y: 2), standardMasks()) == nil)
    }

    @Test("Where parts overlap, the part drawn on top wins")
    func topPartWins() throws {
        // body_felino standing places the head's attach (0.5, 0.9) on (0.7, 0.3): the head block covers
        // x 0.5…0.9, y 0.0…0.4 of the creature, over the body's top.
        let masks = standardMasks()
        #expect(hit(NormalizedPoint(x: 0.6, y: 0.3), masks) == RegionKey(part: .head, region: "base"))
        #expect(hit(NormalizedPoint(x: 0.6, y: 0.45), masks) == RegionKey(part: .body, region: "base"))
    }

    @Test("zOrder decides the winner: the default tail is in front, body_ave's tail is behind")
    func zOrderDecides() throws {
        for (body, expected) in [("body_felino", PartSlot.tail), ("body_ave", .body)] {
            var masks = standardMasks(body: body)
            for pose in Pose.allCases {
                masks[catalog.part(body)!.asset(for: pose), .region("base")] = .uniform(255)
            }
            let layout = CreatureLayout(resolved(body: body), pose: .standing)
            let onTail = try #require(layout.transform(for: .tail)).applying(to: NormalizedPoint(x: 0.9, y: 0.5))
            #expect(hit(onTail, masks, body: body)?.part == expected, "\(body)")
        }
    }

    @Test("The touch goes through the part's rotation and offset")
    func followsTransforms() throws {
        // body_felino sitting turns the tail 0.35 rad. A small square near the attach point is found only where
        // the rotation puts it, not where a plain move would.
        var masks = MaskSet()
        let square = TestRect(minX: 0.83, minY: 0.47, maxX: 0.85, maxY: 0.49)
        masks["tail_dragon", .region("base")] = .shape { square.contains($0) }
        let layout = CreatureLayout(resolved(), pose: .sitting)
        let center = NormalizedPoint(x: 0.84, y: 0.48)
        let rotated = try #require(layout.transform(for: .tail)).applying(to: center)
        #expect(hit(rotated, masks, pose: .sitting) == RegionKey(part: .tail, region: "base"))
        let moveOnly = center + NormalizedPoint(x: 0.2 - 0.9, y: 0.8 - 0.5)
        #expect(hit(moveOnly, masks, pose: .sitting) == nil)

        // body_felino flying turns the head -0.1 rad and lifts it by 0.02.
        let chin = TestRect(minX: 0.49, minY: 0.79, maxX: 0.51, maxY: 0.81)
        masks["head_jaguar", .region("base")] = .shape { chin.contains($0) }
        let flying = try #require(CreatureLayout(resolved(), pose: .flying).transform(for: .head))
        let placed = flying.applying(to: NormalizedPoint(x: 0.5, y: 0.8))
        #expect(hit(placed, masks, pose: .flying) == RegionKey(part: .head, region: "base"))
        let withoutLift = placed - NormalizedPoint(x: 0, y: 0.02)
        #expect(hit(withoutLift, masks, pose: .flying) == nil)
    }

    @Test("Without wings, wing masks are never read")
    func noWings() {
        var masks = standardMasks()
        masks["wings_monarca", .region("base")] = .uniform(255)
        // Top right: only the wings' artboard reaches it (body_felino standing puts the wings' attach on
        // (0.45, 0.28)).
        let corner = NormalizedPoint(x: 0.93, y: 0.05)
        var asked: Set<String> = []
        let key = RegionHitTester.region(at: corner, in: resolved(wings: nil), pose: .flying) {
            asset, layer in
            asked.insert(asset)
            return masks[asset, layer]
        }
        #expect(key == nil)
        #expect(!asked.contains("wings_monarca"))
        #expect(asked.contains("body_felino_flying"), "body art is per pose")
        #expect(hit(corner, masks) == RegionKey(part: .wings, region: "base"), "with wings, the same point is a wing")
    }

    @Test("A part without masks is skipped")
    func missingMasks() {
        var masks = standardMasks()
        masks["head_jaguar", .region("base")] = nil
        #expect(hit(NormalizedPoint(x: 0.6, y: 0.3), masks) == RegionKey(part: .body, region: "base"))
    }

    @Test("Above 0.5 counts, 0.5 and below doesn't (PDF §6)")
    func threshold() {
        var masks = MaskSet()
        masks["body_felino_standing", .region("base")] = .uniform(127)
        #expect(hit(NormalizedPoint(x: 0.5, y: 0.5), masks) == nil)
        masks["body_felino_standing", .region("base")] = .uniform(128)
        #expect(hit(NormalizedPoint(x: 0.5, y: 0.5), masks) == RegionKey(part: .body, region: "base"))
    }

    /// Body art whose two regions leave a 0.02 gap around the belly, covered by a line, plus a stray whisker line
    /// outside the body, with full-cover wings underneath.
    func outlineMasks() -> MaskSet {
        var masks = MaskSet()
        let gap = Self.belly.insetBy(-0.02)
        let whisker = TestRect(minX: 0.85, minY: 0.1, maxX: 0.95, maxY: 0.12)
        masks["body_felino_standing", .region("base")] = .shape { Self.bodyRect.contains($0) && !gap.contains($0) }
        masks["body_felino_standing", .region("belly")] = .shape { Self.belly.contains($0) }
        masks["body_felino_standing", .lineArt] = .shape {
            (gap.contains($0) && !Self.belly.contains($0)) || whisker.contains($0)
        }
        masks["wings_monarca", .region("base")] = .uniform(255)
        return masks
    }

    @Test("A touch on the outline picks the nearest region under it")
    func outlinePicksNearest() {
        let masks = outlineMasks()
        // The gap runs from x 0.6 to 0.62 right of the belly: near its left side the belly is closer, near its
        // right side the base is.
        #expect(hit(NormalizedPoint(x: 0.604, y: 0.6), masks) == RegionKey(part: .body, region: "belly"))
        #expect(hit(NormalizedPoint(x: 0.617, y: 0.6), masks) == RegionKey(part: .body, region: "base"))
    }

    @Test("A bare outline hides what's below it")
    func bareOutline() {
        let masks = outlineMasks()
        #expect(hit(NormalizedPoint(x: 0.9, y: 0.11), masks) == nil, "the whisker covers the wings")
        #expect(hit(NormalizedPoint(x: 0.9, y: 0.15), masks) == RegionKey(part: .wings, region: "base"))
    }

    @Test("An outline with no regions loaded gives nothing")
    func outlineWithoutRegions() {
        var masks = MaskSet()
        masks["body_felino_standing", .lineArt] = .uniform(255)
        #expect(hit(NormalizedPoint(x: 0.5, y: 0.5), masks) == nil)
    }

    @Test("The threshold and search radius match the docs")
    func searchOrder() {
        #expect(RegionHitTester.outlineSearchRadius == 3)
        #expect(RegionHitTester.threshold == 0.5)
    }
}
