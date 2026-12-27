import AlebrijeCore
import Testing
import UIKit

@testable import MiAlebrije

/// Masks built from the placeholder art. The points come from `scripts/make-placeholder-art.py`: the felino's torso is
/// an ellipse centered at (0.45, 0.58), 0.25 × 0.14, with the belly centered at (0.47, 0.67).
@Suite("Mask cache")
struct MaskCacheTests {
    static let belly = NormalizedPoint(x: 0.47, y: 0.67)
    static let torsoTop = NormalizedPoint(x: 0.45, y: 0.44)

    @Test("Masks are 256 × 256 and match the region's shape")
    func maskShape() throws {
        let cache = MaskCache(art: .app)
        let belly = try #require(cache.mask(asset: "body_felino_standing", layer: .region("belly")))
        #expect(belly.width == 256 && belly.height == 256)
        #expect(belly.alpha(at: Self.belly) > 0.5)
        #expect(belly.alpha(at: NormalizedPoint(x: 0.02, y: 0.02)) == 0)
        #expect(belly.alpha(at: NormalizedPoint(x: 0.47, y: 0.5)) == 0, "above the belly is the base")
        let base = try #require(cache.mask(asset: "body_felino_standing", layer: .region("base")))
        #expect(base.alpha(at: NormalizedPoint(x: 0.47, y: 0.5)) > 0.5)
        #expect(base.alpha(at: Self.belly) < 0.5)
    }

    @Test("Row 0 is the top of the art")
    func rowsGoDown() throws {
        // The legs hang below the torso: opaque near the bottom, transparent at the same height mirrored up.
        let legs = try #require(MaskCache(art: .app).mask(asset: "body_felino_standing", layer: .region("legs")))
        #expect(legs.alpha(at: NormalizedPoint(x: 0.30, y: 0.80)) > 0.5)
        #expect(legs.alpha(at: NormalizedPoint(x: 0.30, y: 0.20)) == 0)
    }

    @Test("The line art traces the outline")
    func lineArt() throws {
        let line = try #require(MaskCache(art: .app).mask(asset: "body_felino_standing", layer: .lineArt))
        #expect(line.alpha(at: Self.torsoTop) > 0.5)
        #expect(line.alpha(at: NormalizedPoint(x: 0.47, y: 0.55)) == 0, "no line in the middle of a region")
    }

    @Test("A second request is served from the cache")
    func caches() throws {
        let cache = MaskCache(art: .app)
        _ = cache.mask(asset: "head_jaguar", layer: .region("base"))
        _ = cache.mask(asset: "head_jaguar", layer: .region("base"))
        #expect(cache.buildCount == 1)
        #expect(cache.mask(asset: "head_nope", layer: .lineArt) == nil, "missing art gives no mask")
    }

    @Test("A part's box matches the placeholder art and is worked out once")
    func visibleBounds() throws {
        // The dragon tail's line art spans x 676…957 and y 338…560 of the 1024 artboard (placeholder script),
        // plus the stroke and a pixel of rounding.
        let cache = MaskCache(art: .app)
        let bounds = try #require(cache.visibleBounds(asset: "tail_dragon"))
        #expect(abs(bounds.minX - 0.66) < 0.02 && abs(bounds.maxX - 0.935) < 0.02)
        #expect(abs(bounds.minY - 0.33) < 0.02 && abs(bounds.maxY - 0.547) < 0.02)
        _ = cache.visibleBounds(asset: "tail_dragon")
        #expect(cache.buildCount == 1)
        #expect(cache.visibleBounds(asset: "tail_nope") == nil)
    }

    @Test("prepare builds every mask of a creature in a pose")
    func prepare() async throws {
        let catalog = try CatalogLoader.load()
        let alebrije = catalog.resolve(
            AlebrijeConfig(
                headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon"))
        let cache = MaskCache(art: .app)
        await cache.prepare(for: alebrije, pose: .sitting)
        // Regions plus line art: head 3 + 1, body 4 + 1, wings 2 + 1, tail 2 + 1.
        #expect(cache.buildCount == 15)
    }

    @Test("Hit-testing on the real masks finds the belly in every pose", arguments: Pose.allCases)
    func hitTestBelly(pose: Pose) throws {
        let catalog = try CatalogLoader.load()
        let alebrije = catalog.resolve(
            AlebrijeConfig(
                headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon"))
        let decal = try #require(alebrije.body.variants?[pose]).decalTransform
        let cache = MaskCache(art: .app)
        let key = RegionHitTester.region(at: decal.applying(to: Self.belly), in: alebrije, pose: pose) {
            cache.mask(asset: $0, layer: $1)
        }
        #expect(key == RegionKey(part: .body, region: "belly"))
    }
}
