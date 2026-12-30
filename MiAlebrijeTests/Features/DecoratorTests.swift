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
