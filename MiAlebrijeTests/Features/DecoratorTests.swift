import AlebrijeCore
import Foundation
import Testing

@testable import MiAlebrije

@Suite("Screen 5 state")
@MainActor
struct DecoratorModelTests {
    private let catalog = CatalogLoader.app

    @Test("Pintar is the default tool, with the first item of every list picked")
    func defaults() throws {
        let model = DecoratorModel(catalog: catalog)
        #expect(model.tool == .paint)
        #expect(model.selection == DecorationSelection(firstOf: catalog))
        #expect(!model.isShowingHint)
    }

    @Test("Each tool keeps its own pick when switching tools")
    func picksPerTool() throws {
        let model = DecoratorModel(catalog: catalog)
        let lastColor = try #require(catalog.colors.last?.id)
        model.select(.paint(lastColor))
        model.tool = .patterns
        model.select(.pattern(nil))
        model.tool = .shine
        let lastShine = try #require(catalog.shines.last?.id)
        model.select(.shine(lastShine))
        model.tool = .paint
        #expect(model.selection.colorID == lastColor)
        #expect(model.selection.patternID == nil, "Sin patrón")
        #expect(model.selection.shineID == lastShine)
    }

    @Test("The tray lists each tool's options; patterns start with Sin patrón")
    func trayItems() {
        let model = DecoratorModel(catalog: catalog)
        #expect(model.items(in: catalog).count == catalog.colors.count)
        model.tool = .patterns
        #expect(model.items(in: catalog).first == .pattern(nil))
        #expect(model.items(in: catalog).count == catalog.patterns.count + 1)
        model.tool = .shine
        #expect(model.items(in: catalog).count == catalog.shines.count)
        model.tool = .stickers
        #expect(model.items(in: catalog).count == catalog.stickers.count)
    }

    @Test("Exactly the picked item reads as selected, in every tool")
    func selectedItem() {
        let model = DecoratorModel(catalog: catalog)
        for tool in DecorationTool.allCases {
            model.tool = tool
            let selected = model.items(in: catalog).filter { $0.isSelected(in: model.selection) }
            #expect(selected.count == 1, "\(tool)")
        }
    }

    @Test("Item IDs and name keys")
    func itemNames() {
        #expect(DecoratorItem.paint("color_turquesa").id == "paint.color_turquesa")
        #expect(DecoratorItem.pattern(nil).id == "pattern.none")
        #expect(DecoratorItem.pattern(nil).nameKey == "decorator.noPattern")
        #expect(DecoratorItem.pattern("pattern_rayas").nameKey == "catalog.pattern_rayas")
        #expect(DecoratorItem.sticker("sticker_calaverita").nameKey == "catalog.sticker_calaverita")
    }

    @Test("With nothing decorated, Siguiente first shows the hint, then goes on")
    func hintOnce() {
        let model = DecoratorModel(catalog: catalog)
        #expect(!model.forward(hasDecoration: false))
        #expect(model.isShowingHint)
        #expect(model.forward(hasDecoration: false))
        #expect(!model.isShowingHint)
    }

    @Test("With decoration, Siguiente goes on at once")
    func noHintWhenDecorated() {
        let model = DecoratorModel(catalog: catalog)
        #expect(model.forward(hasDecoration: true))
        #expect(!model.isShowingHint)
    }

    @Test("The canvas summary counts decorated regions and flowers, in Spanish plurals")
    func canvasSummary() {
        var config = AlebrijeConfig.default(from: catalog)
        #expect(DecoratorCanvas.summary(of: config) == "Sin decorar")
        config.regions[RegionKey(part: .body, region: "belly")] = RegionStyle(colorID: "color_turquesa")
        #expect(DecoratorCanvas.summary(of: config) == "1 parte decorada")
        config.regions[RegionKey(part: .head, region: "base")] = RegionStyle(shineID: "gold")
        config.regions[RegionKey(part: .tail, region: "tip")] = RegionStyle(patternID: "pattern_rayas")
        let flower = Sticker(stickerID: "sticker_cempasuchil", part: .body, position: NormalizedPoint(x: 0.5, y: 0.5))
        config.stickers = [flower, flower]
        #expect(DecoratorCanvas.summary(of: config) == "3 partes decoradas, 2 flores")
        config.regions = [:]
        config.stickers = [flower]
        #expect(DecoratorCanvas.summary(of: config) == "1 flor")
    }

    @Test("Coming back to the screen hides the hint, so it shows again")
    func hintResets() {
        let model = DecoratorModel(catalog: catalog)
        _ = model.forward(hasDecoration: false)
        model.hideHint()
        #expect(!model.forward(hasDecoration: false), "the hint again")
    }
}

@Suite("Screen 5 stickers")
@MainActor
struct StickerPlacementTests {
    private let catalog = CatalogLoader.app
    private var alebrije: ResolvedAlebrije { catalog.resolve(.default(from: catalog)) }

    @Test("A tapped sticker lands on the body, inside its drawing")
    func tapped() throws {
        let sticker = StickerPlacement.tapped("sticker_cempasuchil", on: alebrije)
        #expect(sticker.part == .body)
        let bounds = try #require(MaskCache.shared.visibleBounds(asset: alebrije.body.asset(for: .standing)))
        #expect((bounds.minX...bounds.maxX).contains(sticker.position.x))
        #expect((bounds.minY...bounds.maxY).contains(sticker.position.y))
    }

    @Test("A dropped sticker lands on the part under it; off the creature it doesn't")
    func dropped() throws {
        let onBelly = try #require(
            StickerPlacement.dropped("sticker_calaverita", at: NormalizedPoint(x: 0.47, y: 0.67), on: alebrije))
        #expect(onBelly.part == .body)
        #expect(
            StickerPlacement.dropped("sticker_calaverita", at: NormalizedPoint(x: 0.03, y: 0.03), on: alebrije) == nil)
    }

    @Test("A moved sticker keeps its identity; moved off the creature it goes back")
    func moved() throws {
        let sticker = StickerPlacement.tapped("sticker_cempasuchil", on: alebrije)
        let canvas = StickerCanvas(alebrije)
        let shown = try #require(canvas.placement(of: sticker))
        let nudged = canvas.adjusted(
            shown, part: .body, translation: NormalizedPoint(x: 0.01, y: 0), magnification: 1.5, angle: 0.3)
        let moved = try #require(StickerPlacement.moved(sticker, to: nudged, on: alebrije))
        #expect(moved.id == sticker.id && moved.part == .body)
        #expect(abs(moved.scale - 1.5) < 1e-6)
        var away = shown
        away.center = NormalizedPoint(x: 0.03, y: 0.03)
        #expect(StickerPlacement.moved(sticker, to: away, on: alebrije) == nil)
    }

    @Test("The 31st sticker isn't added; the ghost says so for a while")
    func stickerLimit() {
        let draft = AlebrijeDraft(newFrom: catalog)
        let model = DecoratorModel(catalog: catalog)
        for _ in 0..<AlebrijeConfig.maxStickers {
            #expect(model.add(StickerPlacement.tapped("sticker_cempasuchil", on: alebrije), to: draft))
        }
        #expect(!model.isShowingStickerLimit)
        #expect(!model.add(StickerPlacement.tapped("sticker_cempasuchil", on: alebrije), to: draft))
        #expect(draft.config.stickers.count == AlebrijeConfig.maxStickers)
        #expect(model.isShowingStickerLimit)
    }
}

@Suite("Screen 5 VoiceOver")
@MainActor
struct DecoratorAccessibilityTests {
    private let catalog = CatalogLoader.app
    private var alebrije: ResolvedAlebrije { catalog.resolve(.default(from: catalog)) }

    @Test("The canvas offers one action per region for the active tool, none for Flores")
    func regionActions() {
        let regionCount = alebrije.partsInDrawOrder.map(\.regions.count).reduce(0, +)
        let paint = DecoratorAccessibility.regionActions(for: .paint, on: alebrije)
        #expect(paint.count == regionCount)
        #expect(Set(paint.map(\.region)).count == regionCount)
        #expect(
            paint.contains { $0.name == "Pintar cuerpo, panza" && $0.region == RegionKey(part: .body, region: "belly") }
        )
        #expect(paint.first?.region.part == .head, "Head first")
        #expect(
            DecoratorAccessibility.regionActions(for: .patterns, on: alebrije).contains {
                $0.name == "Patrón en cuerpo, panza"
            })
        #expect(
            DecoratorAccessibility.regionActions(for: .shine, on: alebrije).contains {
                $0.name == "Brillo en cola, punta"
            })
        #expect(DecoratorAccessibility.regionActions(for: .stickers, on: alebrije).isEmpty)
    }

    @Test("A placed sticker reads its name and part")
    func stickerLabel() {
        let sticker = Sticker(stickerID: "sticker_calaverita", part: .body, position: NormalizedPoint(x: 0.5, y: 0.5))
        #expect(DecoratorAccessibility.stickerLabel(sticker) == "Calaverita en el cuerpo")
        var onHead = sticker
        onHead.part = .head
        #expect(DecoratorAccessibility.stickerLabel(onHead) == "Calaverita en la cabeza")
    }

    @Test("Agrandar and Achicar stay within 0.5×–2×; Girar turns; Quitar doesn't resize")
    func stickerActions() {
        #expect(DecoratorAccessibility.StickerAction.bigger.magnification > 1)
        #expect(DecoratorAccessibility.StickerAction.smaller.magnification < 1)
        #expect(DecoratorAccessibility.StickerAction.turn.angle > 0)
        #expect(DecoratorAccessibility.StickerAction.remove.magnification == 1)
        let names = DecoratorAccessibility.StickerAction.allCases.map {
            Bundle.main.localizedString(forKey: $0.nameKey, value: nil, table: nil)
        }
        #expect(names == ["Agrandar", "Achicar", "Girar", "Quitar"])
    }
}
