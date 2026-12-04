import Foundation
import Testing

@testable import AlebrijeCore

@Suite("Catalog decoding")
struct CatalogDecodingTests {
    @Test("Decodes the M0 placeholder catalog")
    func decodesSample() throws {
        let catalog = try CatalogFixture.sample()
        #expect(catalog.parts(in: .head).map(\.id) == ["head_jaguar", "head_xolo"])
        #expect(catalog.parts(in: .body).map(\.id) == ["body_felino", "body_ave"])
        #expect(catalog.parts(in: .wings).map(\.id) == ["wings_monarca"])
        #expect(catalog.parts(in: .tail).map(\.id) == ["tail_dragon"])
        #expect(catalog.colors.count == 5)
        #expect(catalog.shines.map(\.id) == ["gold", "rainbow", "stars"])
        #expect(catalog.factKeys == ["fact.01", "fact.02", "fact.03"])
        #expect(catalog.randomNames.first == "Chimali")
    }

    @Test("Defaults and lookups")
    func defaultsAndLookups() throws {
        let catalog = try CatalogFixture.sample()
        #expect(catalog.defaultPartID(for: .head) == "head_jaguar")
        #expect(catalog.defaultPart(for: .body).id == "body_felino")
        #expect(catalog.defaultPartID(for: .wings) == "wings_monarca")
        #expect(catalog.defaultPartID(for: .tail) == "tail_dragon")
        #expect(catalog.part("head_xolo")?.slot == .head)
        #expect(catalog.part("nope") == nil)
        #expect(catalog.hasPattern("pattern_rayas") && !catalog.hasPattern("pattern_x"))
        #expect(catalog.hasShine("stars") && !catalog.hasShine("glitter"))
        #expect(catalog.hasSticker("sticker_calaverita") && !catalog.hasSticker("sticker_x"))
        #expect(catalog.defaultScene.id == "scene_ofrenda")
    }

    @Test("Parses paint colors")
    func colors() throws {
        let rosa = try #require(try CatalogFixture.sample().color("color_rosa_mexicano"))
        #expect(rosa.hex == "#E6338A")
        #expect(rosa.rgba == RGBA(hex: "e6338aff"))
        #expect(abs(rosa.rgba.red - 230.0 / 255) < 1e-12)
        #expect(rosa.rgba.alpha == 1)
    }

    @Test("Body variants, attachments and drawing order")
    func bodies() throws {
        let catalog = try CatalogFixture.sample()
        let felino = try #require(catalog.part("body_felino"))
        #expect(felino.drawOrder == [.wings, .body, .head, .tail])
        #expect(felino.asset(for: .sitting) == "body_felino_sitting")
        let sitting = try #require(felino.variants?[.sitting])
        #expect(sitting.anchors[.head] == NormalizedPoint(x: 0.66, y: 0.22))
        #expect(sitting.decalTransform == Affine2D(a: 0.95, b: 0, c: 0, d: 0.9, tx: 0.02, ty: 0.08))
        #expect(sitting.attachments[.tail] == AttachmentAdjust(rotation: 0.35))
        #expect(felino.variants?[.flying]?.decalTransform == .identity, "missing decalTransform means identity")

        let ave = try #require(catalog.part("body_ave"))
        #expect(ave.drawOrder == [.tail, .wings, .body, .head], "zOrder puts the tail behind")
    }

    @Test("Names and assets derive from IDs")
    func derivedNames() throws {
        let catalog = try CatalogFixture.sample()
        let wings = try #require(catalog.part("wings_monarca"))
        #expect(wings.nameKey == "catalog.wings_monarca")
        #expect(wings.thumbnailAsset == "thumb_wings_monarca")
        #expect(wings.asset(for: .flying) == "wings_monarca", "non-body parts reuse one asset in every pose")
        #expect(catalog.colors[0].nameKey == "catalog.color_rosa_mexicano")
    }

    @Test("Reads the PDF §6 body example as written, ignoring displayName and thumbnail")
    func pdfExample() throws {
        let catalog = try Catalog.decode(try Fixture.data("catalog.pdf-example.json"))
        let jaguar = try #require(catalog.part("body_jaguar"))
        #expect(jaguar.slot == .body)
        #expect(jaguar.regions == ["base", "belly", "legs", "spots"])
        #expect(jaguar.variants?[.flying]?.anchors[.tail] == NormalizedPoint(x: 0.08, y: 0.40))
        #expect(jaguar.variants?[.sitting]?.decalTransform == Affine2D(a: 0.95, b: 0, c: 0, d: 0.9, tx: 0.02, ty: 0.08))
    }

    @Test("Placeholder content counts are warnings, not errors")
    func sampleWarnings() throws {
        let warnings = try CatalogFixture.sample().validate()
        #expect(!warnings.isEmpty)
        #expect(warnings.allSatisfy { $0.severity == .warning })
        #expect(warnings.contains { $0.path == "heads" && $0.message.contains("8") })
        #expect(warnings.contains { $0.path == "randomNames" })
        #expect(!warnings.contains { $0.path == "shines" }, "the sample has all 3 shines")
    }

    @Test(
        "Wrong JSON shape reports where",
        arguments: [
            ("", "(root)"),
            (#"{"schemaVersion": 1}"#, "defaults"),
        ])
    func malformed(json: String, path: String) {
        #expect {
            try Catalog.decode(Data(json.utf8))
        } throws: { error in
            guard case CatalogError.malformed(let actual, _) = error else { return false }
            return actual == path
        }
    }

    @Test("Wrong types inside a part report the part's path")
    func malformedPart() throws {
        var json = try CatalogFixture.sampleJSON()
        json.editPart("head_xolo") { $0["regions"] = .string("base") }
        #expect {
            try Catalog.decode(try CatalogFixture.data(json))
        } throws: { error in
            guard case CatalogError.malformed(let path, _) = error else { return false }
            return path == "parts[1].regions"
        }
        #expect(Catalog.lint(try CatalogFixture.data(json)).map(\.path) == ["parts[1].regions"])
    }

    @Test("RGBA parses #RRGGBB and #RRGGBBAA, and rejects anything else")
    func rgbaParsing() {
        #expect(RGBA(hex: "#000000")?.alpha == 1)
        #expect(RGBA(hex: "#FFFFFF80")?.alpha == 128.0 / 255)
        #expect(RGBA(hex: "1A1F5C")?.blue == 0x5C / 255.0)
        for bad in ["", "#FFF", "#GGGGGG", "#12345", "#1234567", "red"] {
            #expect(RGBA(hex: bad) == nil, "\(bad)")
        }
    }
}
