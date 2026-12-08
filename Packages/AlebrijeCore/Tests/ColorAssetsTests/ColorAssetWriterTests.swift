import AlebrijeCore
import Foundation
import Testing

@testable import color_assets

@Suite("color-assets")
struct ColorAssetWriterTests {
    static func tempCatalog() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("color-assets-\(UUID().uuidString)/Assets.xcassets")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("A color set holds the token's sRGB components as Xcode writes them")
    func colorSetContent() throws {
        let json = ColorAssetWriter.colorSetJSON(.bgNight)  // #1A1F5C
        #expect(json.contains(#""red" : "0x1A""#))
        #expect(json.contains(#""green" : "0x1F""#))
        #expect(json.contains(#""blue" : "0x5C""#))
        #expect(json.contains(#""color-space" : "srgb""#))
        #expect(try JSONSerialization.jsonObject(with: Data(json.utf8)) is [String: Any])
    }

    @Test("Single-digit components keep their leading zero")
    func padding() {
        #expect(ColorAssetWriter.colorSetJSON(.white).contains(#""red" : "0xFF""#))
        let navy = ColorAssetWriter.colorSetJSON(.bgNightDeep)  // #12153F
        #expect(navy.contains(#""green" : "0x15""#))
    }

    @Test("One color set per token, plus the catalog, the folder and AccentColor (marigold)")
    func fileList() {
        let files = ColorAssetWriter.files()
        #expect(files.count == ColorToken.allCases.count + 3)
        for token in ColorToken.allCases {
            #expect(files["Colors/\(token.rawValue).colorset/Contents.json"] != nil, "\(token)")
        }
        #expect(files["AccentColor.colorset/Contents.json"] == ColorAssetWriter.colorSetJSON(.marigold))
        for (path, content) in files {
            #expect((try? JSONSerialization.jsonObject(with: Data(content.utf8))) != nil, "\(path)")
        }
    }

    @Test("Writing twice changes nothing the second time, and stale color sets are removed")
    func idempotentAndPrunes() throws {
        let catalog = try Self.tempCatalog()
        defer { try? FileManager.default.removeItem(at: catalog.deletingLastPathComponent()) }

        let first = try ColorAssetWriter.write(to: catalog)
        #expect(first.written.count == ColorToken.allCases.count + 3)
        #expect(first.removed.isEmpty)

        let stale = catalog.appendingPathComponent("Colors/oldColor.colorset")
        try FileManager.default.createDirectory(at: stale, withIntermediateDirectories: true)
        let second = try ColorAssetWriter.write(to: catalog)
        #expect(second == .init(written: [], removed: ["Colors/oldColor.colorset"]))
        #expect(!FileManager.default.fileExists(atPath: stale.path))
    }

    @Test("A hand-edited color set is put back")
    func repairsEdits() throws {
        let catalog = try Self.tempCatalog()
        defer { try? FileManager.default.removeItem(at: catalog.deletingLastPathComponent()) }
        _ = try ColorAssetWriter.write(to: catalog)
        let path = "Colors/marigold.colorset/Contents.json"
        try Data("{}".utf8).write(to: catalog.appendingPathComponent(path))
        #expect(try ColorAssetWriter.write(to: catalog).written == [path])
    }
}
