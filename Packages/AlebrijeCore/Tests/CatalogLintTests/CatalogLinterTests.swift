import Foundation
import Testing

@testable import catalog_lint

@Suite("catalog-lint")
struct CatalogLinterTests {
    /// `Tests/AlebrijeCoreTests/Fixtures/`, shared with the core tests.
    static let fixtures = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("AlebrijeCoreTests/Fixtures")

    static let sample = fixtures.appendingPathComponent("catalog.sample.json").path

    /// A fresh temporary folder, removed by the caller.
    static func tempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("catalog-lint-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("Parses arguments")
    func parsing() {
        #expect(CatalogLinter.parse(["c.json"]) == .init(catalogPath: "c.json"))
        #expect(
            CatalogLinter.parse(["--assets", "A.xcassets", "c.json", "--strings", "L.xcstrings"])
                == .init(catalogPath: "c.json", assetsPath: "A.xcassets", stringsPath: "L.xcstrings")
        )
        #expect(CatalogLinter.parse([]) == nil)
        #expect(CatalogLinter.parse(["c.json", "d.json"]) == nil)
        #expect(CatalogLinter.parse(["c.json", "--assets"]) == nil)
        #expect(CatalogLinter.parse(["--bogus", "c.json"]) == nil)
    }

    @Test("The sample catalog passes with warnings only")
    func samplePasses() {
        let report = CatalogLinter.run(.init(catalogPath: Self.sample))
        #expect(report.exitCode == 0)
        #expect(report.lines.allSatisfy { !$0.hasPrefix("error:") })
        #expect(report.lines.last?.hasPrefix("catalog-lint: 0 error(s), ") == true)
    }

    @Test("A broken catalog fails with each error on its own line")
    func brokenFails() throws {
        let dir = try Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        var text = try String(contentsOfFile: Self.sample, encoding: .utf8)
        text = text.replacingOccurrences(of: "\"#1FB5B5\"", with: "\"#1FB5B\"")
        text = text.replacingOccurrences(of: "\"tail\": \"tail_dragon\"", with: "\"tail\": \"tail_gone\"")
        let path = dir.appendingPathComponent("catalog.json").path
        try text.write(toFile: path, atomically: true, encoding: .utf8)

        let report = CatalogLinter.run(.init(catalogPath: path))
        #expect(report.exitCode == 1)
        #expect(report.lines.contains { $0.hasPrefix("error: colors[color_turquesa].hex:") })
        #expect(report.lines.contains { $0.hasPrefix("error: defaults.tail:") })
        #expect(report.lines.last?.hasPrefix("catalog-lint: 2 error(s)") == true)
    }

    @Test("An unreadable file is a usage error")
    func unreadable() {
        #expect(CatalogLinter.run(.init(catalogPath: "/nonexistent/catalog.json")).exitCode == 2)
    }

    @Test("Missing images are errors; images inside groups count")
    func assets() throws {
        let dir = try Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let assets = dir.appendingPathComponent("Assets.xcassets")
        let present = ["head_jaguar_line", "Parts/Heads/head_jaguar_shading"]
        for name in present {
            try FileManager.default.createDirectory(
                at: assets.appendingPathComponent("\(name).imageset"),
                withIntermediateDirectories: true
            )
        }
        let report = CatalogLinter.run(.init(catalogPath: Self.sample, assetsPath: assets.path))
        #expect(report.exitCode == 1)
        #expect(
            report.lines.contains(
                "error: assets: missing image 'head_jaguar_base' (expected head_jaguar_base.imageset)"))
        #expect(!report.lines.contains { $0.contains("'head_jaguar_line'") })
        #expect(!report.lines.contains { $0.contains("'head_jaguar_shading'") }, "found inside a group")
        #expect(report.lines.filter { $0.contains("missing image") }.count == 73)
    }

    @Test("Missing strings are warnings")
    func strings() throws {
        let dir = try Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let path = dir.appendingPathComponent("Localizable.xcstrings").path
        let regions = Self.regionNames.map { #""region.\#($0)":{}"# }.joined(separator: ",")
        let catalog =
            #"{"sourceLanguage":"es-MX","strings":{"catalog.head_jaguar":{},"fact.01":{},"#
            + regions + #"},"version":"1.0"}"#
        try catalog.write(toFile: path, atomically: true, encoding: .utf8)

        let report = CatalogLinter.run(.init(catalogPath: Self.sample, stringsPath: path))
        #expect(report.exitCode == 0)
        #expect(report.lines.contains("warning: strings: missing key 'catalog.head_xolo'"))
        #expect(report.lines.contains("warning: strings: missing key 'fact.02'"))
        #expect(!report.lines.contains { $0.contains("'catalog.head_jaguar'") || $0.contains("'fact.01'") })
    }

    /// Every region name in the sample catalog.
    static let regionNames = ["base", "belly", "ears", "legs", "muzzle", "spots", "tip"]

    @Test("A missing region name is an error")
    func regionStrings() throws {
        let dir = try Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let path = dir.appendingPathComponent("Localizable.xcstrings").path
        let present = Self.regionNames.filter { $0 != "muzzle" }.map { #""region.\#($0)":{}"# }
        let catalog =
            #"{"sourceLanguage":"es-MX","strings":{"# + present.joined(separator: ",") + #"},"version":"1.0"}"#
        try catalog.write(toFile: path, atomically: true, encoding: .utf8)

        let report = CatalogLinter.run(.init(catalogPath: Self.sample, stringsPath: path))
        #expect(report.exitCode == 1)
        #expect(report.lines.contains("error: strings: missing key 'region.muzzle'"))
        #expect(!report.lines.contains { $0.contains("'region.base'") })
    }
}
