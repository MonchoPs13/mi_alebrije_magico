import Foundation
import Testing

@testable import AlebrijeCore

@Suite("Catalog.resolve fallbacks")
struct CatalogResolveTests {
    let catalog: Catalog

    init() throws {
        catalog = try CatalogFixture.sample()
    }

    func config(
        head: String = "head_jaguar",
        body: String = "body_felino",
        wings: String? = "wings_monarca",
        tail: String = "tail_dragon",
        regions: [RegionKey: RegionStyle] = [:],
        stickers: [Sticker] = []
    ) -> AlebrijeConfig {
        AlebrijeConfig(headID: head, bodyID: body, wingsID: wings, tailID: tail, regions: regions, stickers: stickers)
    }

    static let belly = RegionKey(part: .body, region: "belly")

    @Test("A design that matches the catalog is unchanged")
    func validDesignUnchanged() {
        let design = config(
            regions: [
                Self.belly: RegionStyle(
                    colorID: "color_amarillo", patternID: "pattern_puntos", patternColorID: "color_morado",
                    shineID: "gold")
            ],
            stickers: [Sticker(stickerID: "sticker_calaverita", part: .wings, position: .center)]
        )
        let resolved = catalog.resolve(design)
        #expect(resolved.config == design)
        #expect(!resolved.wasRepaired)
        #expect(resolved.head.id == "head_jaguar")
        #expect(resolved.wings?.id == "wings_monarca")
    }

    @Test(
        "Unknown head, body or tail becomes the slot's default",
        arguments: [(PartSlot.head, "head_jaguar"), (.body, "body_felino"), (.tail, "tail_dragon")]
    )
    func unknownPartFallsBack(slot: PartSlot, expected: String) {
        var design = config(head: "head_xolo", body: "body_ave")
        switch slot {
        case .head: design.headID = "head_gone"
        case .body: design.bodyID = "body_gone"
        case .tail: design.tailID = "tail_gone"
        case .wings: break
        }
        let resolved = catalog.resolve(design)
        #expect(resolved.part(for: slot)?.id == expected)
        #expect(resolved.config.partID(for: slot) == expected)
        #expect(resolved.wasRepaired)
    }

    @Test("A part from another slot becomes the default")
    func wrongSlotFallsBack() {
        let resolved = catalog.resolve(config(head: "body_ave"))
        #expect(resolved.head.id == "head_jaguar")
    }

    @Test("Unknown wings become the default wings; no wings stay \"Sin alas\"")
    func wings() {
        #expect(catalog.resolve(config(wings: "wings_gone")).wings?.id == "wings_monarca")
        let none = catalog.resolve(config(wings: nil))
        #expect(none.wings == nil)
        #expect(none.config.wingsID == nil)
        #expect(!none.wasRepaired)
    }

    @Test("Styles for a region the part doesn't have are dropped")
    func unknownRegion() {
        let resolved = catalog.resolve(
            config(regions: [RegionKey(part: .head, region: "horns"): RegionStyle(colorID: "color_amarillo")]))
        #expect(resolved.config.regions.isEmpty)
        #expect(resolved.wasRepaired)
    }

    @Test("Styles for wings that aren't there are dropped")
    func regionOnMissingWings() {
        let resolved = catalog.resolve(
            config(
                wings: nil, regions: [RegionKey(part: .wings, region: "base"): RegionStyle(colorID: "color_amarillo")]))
        #expect(resolved.config.regions.isEmpty)
    }

    @Test("An unknown color becomes white, keeping the rest of the style")
    func unknownColor() {
        let resolved = catalog.resolve(
            config(regions: [Self.belly: RegionStyle(colorID: "color_gone", shineID: "stars")]))
        #expect(resolved.config.regions[Self.belly] == RegionStyle(shineID: "stars"))
    }

    @Test("A region whose only decoration was an unknown color is removed")
    func emptiedStyleRemoved() {
        let resolved = catalog.resolve(config(regions: [Self.belly: RegionStyle(colorID: "color_gone")]))
        #expect(resolved.config.regions[Self.belly] == nil)
    }

    @Test("An unknown pattern is dropped together with its pattern color")
    func unknownPattern() {
        let style = RegionStyle(colorID: "color_amarillo", patternID: "pattern_gone", patternColorID: "color_morado")
        let resolved = catalog.resolve(config(regions: [Self.belly: style]))
        #expect(resolved.config.regions[Self.belly] == RegionStyle(colorID: "color_amarillo"))
    }

    @Test("An unknown pattern color becomes white, keeping the pattern")
    func unknownPatternColor() {
        let style = RegionStyle(patternID: "pattern_rayas", patternColorID: "color_gone")
        let resolved = catalog.resolve(config(regions: [Self.belly: style]))
        #expect(resolved.config.regions[Self.belly] == RegionStyle(patternID: "pattern_rayas"))
    }

    @Test("An unknown shine is dropped")
    func unknownShine() {
        let resolved = catalog.resolve(
            config(regions: [Self.belly: RegionStyle(colorID: "color_amarillo", shineID: "glitter")]))
        #expect(resolved.config.regions[Self.belly] == RegionStyle(colorID: "color_amarillo"))
    }

    @Test("Unknown stickers and stickers on missing wings are dropped")
    func stickers() {
        let kept = Sticker(stickerID: "sticker_cempasuchil", part: .body, position: .center)
        let design = config(
            wings: nil,
            stickers: [
                kept,
                Sticker(stickerID: "sticker_gone", part: .head, position: .center),
                Sticker(stickerID: "sticker_calaverita", part: .wings, position: .center),
            ]
        )
        #expect(catalog.resolve(design).config.stickers == [kept])
    }

    @Test("Only the first 30 stickers are kept")
    func stickerLimit() {
        let stickers = (0..<35).map { _ in Sticker(stickerID: "sticker_cempasuchil", part: .body, position: .center) }
        let resolved = catalog.resolve(config(stickers: stickers))
        #expect(resolved.config.stickers == Array(stickers.prefix(30)))
        #expect(resolved.wasRepaired)
    }

    @Test("A saved design from the v1 fixture resolves: its missing body falls back, its paint stays")
    func fixtureDesign() throws {
        let saved = try ConfigCodec.decode(try Fixture.data("config-v1.json"))
        let resolved = catalog.resolve(saved)
        #expect(resolved.body.id == "body_felino", "body_jaguar isn't in the sample catalog")
        #expect(resolved.config.regions[Self.belly]?.patternID == "pattern_puntos", "felino also has a belly")
        #expect(resolved.config.stickers.count == 1)
        #expect(resolved.wasRepaired)
    }

    @Test("Parts come back in the body's drawing order")
    func drawOrder() {
        #expect(catalog.resolve(config()).partsInDrawOrder.map(\.slot) == [.wings, .body, .head, .tail])
        #expect(
            catalog.resolve(config(body: "body_ave")).partsInDrawOrder.map(\.slot) == [.tail, .wings, .body, .head])
        #expect(catalog.resolve(config(wings: nil)).partsInDrawOrder.map(\.slot) == [.body, .head, .tail])
    }
}
