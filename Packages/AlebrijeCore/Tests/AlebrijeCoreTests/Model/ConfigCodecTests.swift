import Foundation
import Testing

@testable import AlebrijeCore

@Suite("ConfigCodec")
struct ConfigCodecTests {
    static let stickerID = UUID(uuidString: "6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F")!

    /// The same design as `Fixtures/config-v1.json`.
    static let sample = AlebrijeConfig(
        headID: "head_jaguar",
        bodyID: "body_jaguar",
        wingsID: "wings_monarca",
        tailID: "tail_dragon",
        regions: [
            RegionKey(part: .body, region: "base"): RegionStyle(colorID: "color_rosa_mexicano"),
            RegionKey(part: .body, region: "belly"): RegionStyle(
                colorID: "color_amarillo",
                patternID: "pattern_puntos",
                patternColorID: "color_morado"
            ),
            RegionKey(part: .head, region: "base"): RegionStyle(colorID: "color_turquesa", shineID: "gold"),
            RegionKey(part: .wings, region: "base"): RegionStyle(
                colorID: "color_naranja_cempasuchil",
                shineID: "rainbow"
            ),
        ],
        stickers: [
            Sticker(
                id: stickerID,
                stickerID: "sticker_cempasuchil",
                part: .body,
                position: NormalizedPoint(x: 0.42, y: 0.55),
                scale: 1.25,
                rotation: 0.3
            )
        ]
    )

    @Test("Round trip is lossless")
    func roundTrip() throws {
        let decoded = try ConfigCodec.decode(try ConfigCodec.encode(Self.sample))
        #expect(decoded == Self.sample)
    }

    @Test("Round trip keeps \"Sin alas\" (no wings) and empty decoration")
    func roundTripWithoutWings() throws {
        let plain = AlebrijeConfig(headID: "head_gato", bodyID: "body_ave", wingsID: nil, tailID: "tail_pez")
        let decoded = try ConfigCodec.decode(try ConfigCodec.encode(plain))
        #expect(decoded == plain)
        #expect(!decoded.hasWings)
    }

    @Test("Equal designs encode to identical bytes, whatever order regions were added in")
    func byteStable() throws {
        var reversed = AlebrijeConfig(
            headID: Self.sample.headID,
            bodyID: Self.sample.bodyID,
            wingsID: Self.sample.wingsID,
            tailID: Self.sample.tailID,
            stickers: Self.sample.stickers
        )
        for (key, style) in Self.sample.regions.sorted(by: { $0.key.stringValue > $1.key.stringValue }) {
            reversed.regions[key] = style
        }
        #expect(try ConfigCodec.encode(reversed) == ConfigCodec.encode(Self.sample))
        #expect(try ConfigCodec.encode(Self.sample) == ConfigCodec.encode(Self.sample))
    }

    @Test("Golden JSON for a small design: sorted keys, regions as an object, nil fields omitted")
    func goldenJSON() throws {
        let config = AlebrijeConfig(
            headID: "h",
            bodyID: "b",
            wingsID: nil,
            tailID: "t",
            regions: [RegionKey(part: .body, region: "belly"): RegionStyle(colorID: "c")]
        )
        let json = String(decoding: try ConfigCodec.encode(config), as: UTF8.self)
        #expect(
            json
                == #"{"bodyID":"b","headID":"h","regions":{"body.belly":{"colorID":"c"}},"schemaVersion":1,"stickers":[],"tailID":"t"}"#
        )
    }

    @Test("Encoding always writes the current schema version")
    func encodeWritesCurrentVersion() throws {
        var config = Self.sample
        config.schemaVersion = 0
        let decoded = try ConfigCodec.decode(try ConfigCodec.encode(config))
        #expect(decoded.schemaVersion == AlebrijeConfig.currentSchemaVersion)
    }

    @Test("Decodes the v1 fixture")
    func decodesV1Fixture() throws {
        let decoded = try ConfigCodec.decode(try Fixture.data("config-v1.json"))
        #expect(decoded == Self.sample)
    }

    @Test("Missing regions and stickers decode as empty")
    func missingCollections() throws {
        let json = #"{"schemaVersion":1,"headID":"h","bodyID":"b","tailID":"t"}"#
        let decoded = try ConfigCodec.decode(Data(json.utf8))
        #expect(decoded.regions.isEmpty)
        #expect(decoded.stickers.isEmpty)
        #expect(decoded.wingsID == nil)
    }

    @Test("Migrates older versions step by step")
    func migratesV0() throws {
        let renameWings = ConfigMigration(fromVersion: 0) { json in
            var json = json
            json["wingsID"] = json["wings"]
            json["wings"] = nil
            return json
        }
        let decoded = try ConfigCodec.decode(try Fixture.data("config-v0.json"), migrations: [renameWings])
        #expect(decoded.schemaVersion == 1)
        #expect(decoded.wingsID == "wings_monarca")
        #expect(decoded.regions[RegionKey(part: .body, region: "base")]?.colorID == "color_rosa_mexicano")
    }

    @Test("An older version with no migration path is corrupt")
    func missingMigration() throws {
        #expect(throws: ConfigCodecError.corrupt) {
            try ConfigCodec.decode(try Fixture.data("config-v0.json"))
        }
    }

    @Test("A migration that fails makes the data corrupt")
    func failingMigration() throws {
        struct Boom: Error {}
        let failing = ConfigMigration(fromVersion: 0) { _ in throw Boom() }
        #expect(throws: ConfigCodecError.corrupt) {
            try ConfigCodec.decode(try Fixture.data("config-v0.json"), migrations: [failing])
        }
    }

    @Test("Data from a newer app reports its version")
    func futureVersion() {
        let json = #"{"schemaVersion":7,"headID":"h","bodyID":"b","tailID":"t"}"#
        #expect(throws: ConfigCodecError.unsupportedFutureVersion(7)) {
            try ConfigCodec.decode(Data(json.utf8))
        }
    }

    @Test(
        "Unreadable data is corrupt, never a crash",
        arguments: [
            "",
            "not json",
            "[]",
            #"{"headID":"h","bodyID":"b","tailID":"t"}"#,
            #"{"schemaVersion":"1","headID":"h","bodyID":"b","tailID":"t"}"#,
            #"{"schemaVersion":1.5,"headID":"h","bodyID":"b","tailID":"t"}"#,
            #"{"schemaVersion":-1,"headID":"h","bodyID":"b","tailID":"t"}"#,
            #"{"schemaVersion":1,"bodyID":"b","tailID":"t"}"#,
            #"{"schemaVersion":1,"headID":"h","bodyID":"b","tailID":"t","regions":{"belly":{}}}"#,
            #"{"schemaVersion":1,"headID":"h","bodyID":"b","tailID":"t","regions":{"arm.x":{}}}"#,
            #"{"schemaVersion":1,"headID":"h","bodyID":"b","tailID":"t","stickers":[{"id":"x"}]}"#,
        ]
    )
    func corrupt(json: String) {
        #expect(throws: ConfigCodecError.corrupt) {
            try ConfigCodec.decode(Data(json.utf8))
        }
    }
}

@Suite("AlebrijeConfig model")
struct AlebrijeConfigModelTests {
    @Test("A design with nothing applied isn't decorated")
    func plainIsNotDecorated() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: "w", tailID: "t")
        #expect(!config.isDecorated)
        config.regions[RegionKey(part: .body, region: "base")] = RegionStyle()
        #expect(!config.isDecorated, "An empty style still looks white")
    }

    @Test(
        "Any fill, pattern, shine or sticker counts as decorated",
        arguments: [
            RegionStyle(colorID: "c"),
            RegionStyle(patternID: "p"),
            RegionStyle(shineID: "gold"),
        ]
    )
    func decorated(style: RegionStyle) {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        config.regions[RegionKey(part: .head, region: "base")] = style
        #expect(config.isDecorated)
    }

    @Test("A sticker alone counts as decorated")
    func stickerDecorates() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        config.stickers.append(Sticker(stickerID: "s", part: .body, position: .center))
        #expect(config.isDecorated)
    }

    @Test("partID(for:) reads each slot")
    func partIDs() {
        let config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        #expect(config.partID(for: .head) == "h")
        #expect(config.partID(for: .body) == "b")
        #expect(config.partID(for: .wings) == nil)
        #expect(config.partID(for: .tail) == "t")
    }
}

@Suite("RegionKey")
struct RegionKeyTests {
    @Test("Parses \"<slot>.<region>\"")
    func parses() {
        #expect(RegionKey(stringValue: "body.belly") == RegionKey(part: .body, region: "belly"))
        #expect(RegionKey(stringValue: "wings.base")?.stringValue == "wings.base")
    }

    @Test("Rejects malformed keys", arguments: ["belly", "arm.base", "body.", ".base", ""])
    func rejects(string: String) {
        #expect(RegionKey(stringValue: string) == nil)
    }

    @Test("Encodes on its own as a string")
    func encodesAsString() throws {
        let data = try JSONEncoder().encode(RegionKey(part: .tail, region: "tip"))
        #expect(String(decoding: data, as: UTF8.self) == #""tail.tip""#)
        #expect(try JSONDecoder().decode(RegionKey.self, from: data) == RegionKey(part: .tail, region: "tip"))
    }
}

@Suite("Sticker")
struct StickerTests {
    @Test("Scale is clamped to 0.5…2 when created", arguments: [(0.1, 0.5), (1.0, 1.0), (3.0, 2.0), (.nan, 1.0)])
    func clampsOnInit(input: Double, expected: Double) {
        #expect(Sticker(stickerID: "s", part: .body, position: .center, scale: input).scale == expected)
    }

    @Test("Scale is clamped when changed")
    func clampsOnSet() {
        var sticker = Sticker(stickerID: "s", part: .body, position: .center)
        sticker.scale = 9
        #expect(sticker.scale == 2)
        sticker.scale = 0
        #expect(sticker.scale == 0.5)
    }

    @Test("Scale is clamped when decoded")
    func clampsOnDecode() throws {
        let json =
            #"{"id":"6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F","stickerID":"s","part":"head","position":[0.5,0.5],"scale":5,"rotation":0}"#
        let sticker = try JSONDecoder().decode(Sticker.self, from: Data(json.utf8))
        #expect(sticker.scale == 2)
        #expect(sticker.part == .head)
    }
}
