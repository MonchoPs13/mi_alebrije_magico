import Foundation
import Testing

@testable import AlebrijeCore

@Suite("StickerCanvas")
struct StickerCanvasTests {
    let catalog: Catalog

    init() throws {
        catalog = try CatalogFixture.sample()
    }

    func resolved(wings: String? = "wings_monarca") -> ResolvedAlebrije {
        catalog.resolve(
            AlebrijeConfig(headID: "head_jaguar", bodyID: "body_felino", wingsID: wings, tailID: "tail_dragon"))
    }

    @Test("A body sticker shows where it's stored: the body isn't moved")
    func bodyIsIdentity() throws {
        let canvas = StickerCanvas(resolved())
        let sticker = Sticker(stickerID: "s", part: .body, position: NormalizedPoint(x: 0.4, y: 0.6), scale: 1.5)
        let shown = try #require(canvas.placement(of: sticker))
        #expect(shown.center.isApproximatelyEqual(to: NormalizedPoint(x: 0.4, y: 0.6)))
        #expect(abs(shown.size - Sticker.baseSize * 1.5) < 1e-9)
        #expect(shown.rotation == 0)
    }

    @Test("Every part round-trips between the canvas and its artboard", arguments: PartSlot.allCases)
    func roundTrip(slot: PartSlot) throws {
        // Sitting turns the tail, so the rotation is checked too.
        for layout in [CreatureLayout(resolved(), pose: .standing), CreatureLayout(resolved(), pose: .sitting)] {
            let canvas = StickerCanvas(layout: layout)
            let id = UUID()
            let sticker = Sticker(
                id: id, stickerID: "s", part: slot, position: NormalizedPoint(x: 0.3, y: 0.7), scale: 0.8, rotation: 0.2
            )
            let shown = try #require(canvas.placement(of: sticker))
            let back = try #require(canvas.sticker(shown, on: slot, id: id, stickerID: "s"))
            #expect(back.id == id && back.part == slot && back.stickerID == "s")
            #expect(back.position.isApproximatelyEqual(to: sticker.position, tolerance: 1e-9))
            #expect(abs(back.scale - 0.8) < 1e-9)
            #expect(abs(back.rotation - 0.2) < 1e-9)
        }
    }

    @Test("A turned part adds its turn on the canvas")
    func rotationAddsPartTurn() throws {
        let layout = CreatureLayout(resolved(), pose: .sitting)
        let turn = try #require(layout.transform(for: .tail)).rotation
        #expect(turn != 0, "the sample's sitting pose turns the tail")
        let sticker = Sticker(stickerID: "s", part: .tail, position: NormalizedPoint(x: 0.9, y: 0.5), rotation: 0.1)
        let shown = try #require(StickerCanvas(layout: layout).placement(of: sticker))
        #expect(abs(shown.rotation - (0.1 + turn)) < 1e-9)
    }

    @Test("A sticker moves to another part keeping its place on the canvas")
    func reattach() throws {
        let canvas = StickerCanvas(resolved())
        let shown = CanvasPlacement(center: NormalizedPoint(x: 0.6, y: 0.3), size: Sticker.baseSize, rotation: 0)
        let onHead = try #require(canvas.sticker(shown, on: .head, id: UUID(), stickerID: "s"))
        let headTransform = try #require(canvas.layout.transform(for: .head))
        #expect(headTransform.applying(to: onHead.position).isApproximatelyEqual(to: shown.center, tolerance: 1e-9))
    }

    @Test("A dropped sticker is centered on the drop, upright on screen, at scale 1", arguments: PartSlot.allCases)
    func newSticker(slot: PartSlot) throws {
        let canvas = StickerCanvas(layout: CreatureLayout(resolved(), pose: .sitting))
        let drop = NormalizedPoint(x: 0.55, y: 0.45)
        let sticker = try #require(canvas.newSticker("s", at: drop, on: slot))
        #expect(sticker.part == slot && sticker.stickerID == "s")
        #expect(abs(sticker.scale - 1) < 1e-9)
        let shown = try #require(canvas.placement(of: sticker))
        #expect(shown.center.isApproximatelyEqual(to: drop))
        #expect(abs(shown.rotation) < 1e-9)
        #expect(StickerCanvas(resolved(wings: nil)).newSticker("s", at: drop, on: .wings) == nil)
    }

    @Test("Missing wings have no placement and take no sticker")
    func missingPart() {
        let canvas = StickerCanvas(resolved(wings: nil))
        let sticker = Sticker(stickerID: "s", part: .wings, position: NormalizedPoint(x: 0.5, y: 0.5))
        #expect(canvas.placement(of: sticker) == nil)
        let shown = CanvasPlacement(center: NormalizedPoint(x: 0.5, y: 0.5), size: Sticker.baseSize, rotation: 0)
        #expect(canvas.sticker(shown, on: .wings, id: UUID(), stickerID: "s") == nil)
        #expect(canvas.sizeRange(for: .wings) == (Sticker.baseSize * 0.5)...(Sticker.baseSize * 2))
    }

    @Test("A gesture moves, resizes within 0.5×–2× and turns")
    func adjusted() {
        let canvas = StickerCanvas(resolved())
        let start = CanvasPlacement(center: NormalizedPoint(x: 0.5, y: 0.5), size: Sticker.baseSize, rotation: 0.5)
        let moved = canvas.adjusted(
            start, part: .body, translation: NormalizedPoint(x: 0.1, y: -0.2), magnification: 1.5, angle: 0.25)
        #expect(moved.center.isApproximatelyEqual(to: NormalizedPoint(x: 0.6, y: 0.3)))
        #expect(abs(moved.size - Sticker.baseSize * 1.5) < 1e-12)
        #expect(moved.rotation == 0.75)
        let huge = canvas.adjusted(start, part: .body, translation: .zero, magnification: 10, angle: 0)
        #expect(abs(huge.size - Sticker.baseSize * 2) < 1e-12)
        let tiny = canvas.adjusted(start, part: .body, translation: .zero, magnification: 0.01, angle: 0)
        #expect(abs(tiny.size - Sticker.baseSize * 0.5) < 1e-12)
        let broken = canvas.adjusted(start, part: .body, translation: .zero, magnification: .nan, angle: .infinity)
        #expect(broken.size == start.size && broken.rotation == start.rotation)
    }
}

@Suite("PartFinder")
struct PartFinderTests {
    let catalog: Catalog
    let alebrije: ResolvedAlebrije

    init() throws {
        catalog = try CatalogFixture.sample()
        alebrije = catalog.resolve(
            AlebrijeConfig(headID: "head_jaguar", bodyID: "body_felino", wingsID: nil, tailID: "tail_dragon"))
    }

    static let bodyRect = TestRect(minX: 0.1, minY: 0.2, maxX: 0.8, maxY: 0.8)

    /// The body's base fills `bodyRect`; its outline is a ring just outside it; the head is a block above its
    /// attach point, which sits over the body's top.
    func masks() -> MaskSet {
        var masks = MaskSet()
        let body = alebrije.body.asset(for: .standing)
        masks[body, .region("base")] = .shape { Self.bodyRect.contains($0) }
        masks[body, .lineArt] = .shape {
            Self.bodyRect.insetBy(-0.03).contains($0) && !Self.bodyRect.contains($0)
        }
        masks["head_jaguar", .region("base")] = .shape {
            TestRect(minX: 0.3, minY: 0.6, maxX: 0.7, maxY: 1).contains($0)
        }
        return masks
    }

    func find(_ point: NormalizedPoint, _ masks: MaskSet) -> PartSlot? {
        PartFinder.part(at: point, in: alebrije) { masks[$0, $1] }
    }

    @Test("Finds the part under a region, the top part first")
    func regions() {
        let masks = masks()
        #expect(find(NormalizedPoint(x: 0.3, y: 0.7), masks) == .body)
        #expect(find(NormalizedPoint(x: 0.6, y: 0.3), masks) == .head, "the head is drawn over the body")
    }

    @Test("An outline counts as its part")
    func outline() {
        #expect(find(NormalizedPoint(x: 0.3, y: 0.815), masks()) == .body)
    }

    @Test("Nothing off the creature, or without masks")
    func offCreature() {
        #expect(find(NormalizedPoint(x: 0.95, y: 0.95), masks()) == nil)
        #expect(find(NormalizedPoint(x: 0.3, y: 0.7), MaskSet()) == nil)
    }
}

@Suite("DecorationRules")
struct DecorationRulesTests {
    let belly = RegionKey(part: .body, region: "belly")
    let picks = DecorationSelection(colorID: "turquesa", patternID: "puntos", shineID: "gold", stickerID: "flor")

    @Test("Each tool makes its change")
    func changes() {
        #expect(
            DecorationRules.change(for: .paint, selection: picks, region: belly) == .fill(belly, colorID: "turquesa"))
        #expect(
            DecorationRules.change(for: .patterns, selection: picks, region: belly)
                == .pattern(belly, patternID: "puntos", colorID: "turquesa"))
        #expect(DecorationRules.change(for: .shine, selection: picks, region: belly) == .shine(belly, shineID: "gold"))
        #expect(DecorationRules.change(for: .stickers, selection: picks, region: belly) == nil)
    }

    @Test("Sin patrón removes the pattern; no shine picked does nothing")
    func emptyPicks() {
        var none = picks
        none.patternID = nil
        none.shineID = nil
        #expect(
            DecorationRules.change(for: .patterns, selection: none, region: belly)
                == .pattern(belly, patternID: nil, colorID: "turquesa"))
        #expect(DecorationRules.change(for: .shine, selection: none, region: belly) == nil)
    }

    @Test("The pattern is drawn in the last paint chosen")
    func patternFollowsPaint() throws {
        var draft = DraftState(new: AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t"))
        var selection = picks
        selection.colorID = "rosa"
        try draft.apply(try #require(DecorationRules.change(for: .patterns, selection: selection, region: belly)))
        #expect(draft.config.regions[belly]?.patternColorID == "rosa")
    }

    @Test("Any paint, pattern, shine or sticker counts as decoration")
    func hasDecoration() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        #expect(!DecorationRules.hasDecoration(config))
        config.regions[belly] = RegionStyle()
        #expect(!DecorationRules.hasDecoration(config), "an empty style is no decoration")
        config.regions[belly] = RegionStyle(shineID: "gold")
        #expect(DecorationRules.hasDecoration(config))
        config.regions = [:]
        config.stickers = [Sticker(stickerID: "flor", part: .head, position: NormalizedPoint(x: 0.5, y: 0.5))]
        #expect(DecorationRules.hasDecoration(config))
    }

    @Test("The summary counts decorated regions, not empty styles or stickers")
    func decoratedRegionCount() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        #expect(DecorationRules.decoratedRegionCount(config) == 0)
        config.regions[belly] = RegionStyle(colorID: "color_turquesa")
        config.regions[RegionKey(part: .head, region: "base")] = RegionStyle(shineID: "gold")
        config.regions[RegionKey(part: .tail, region: "tip")] = RegionStyle()
        config.stickers = [Sticker(stickerID: "flor", part: .head, position: NormalizedPoint(x: 0.5, y: 0.5))]
        #expect(DecorationRules.decoratedRegionCount(config) == 2)
    }

    @Test("A tapped sticker lands at the center of the body's drawing")
    func dropPoint() {
        let bounds = MaskBounds(minX: 0.2, minY: 0.4, maxX: 0.6, maxY: 0.8)
        #expect(DecorationRules.dropPoint(bodyBounds: bounds).isApproximatelyEqual(to: NormalizedPoint(x: 0.4, y: 0.6)))
        #expect(DecorationRules.dropPoint(bodyBounds: nil) == NormalizedPoint(x: 0.5, y: 0.5))
    }

    @Test("Screen 5 opens with the first item of each list")
    func firstSelection() throws {
        let catalog = try CatalogFixture.sample()
        let selection = try #require(DecorationSelection(firstOf: catalog))
        #expect(selection.colorID == catalog.colors.first?.id)
        #expect(selection.patternID == catalog.patterns.first?.id)
        #expect(selection.shineID == catalog.shines.first?.id)
        #expect(selection.stickerID == catalog.stickers.first?.id)
    }
}
