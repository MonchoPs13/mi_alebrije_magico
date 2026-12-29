import AlebrijeCore
import Foundation

/// Checks `catalog.json`, and optionally its art and strings, without Xcode. See
/// `docs/guides/add-catalog-content.md`.
struct CatalogLinter {
    static let usage = """
        usage: catalog-lint <catalog.json> [--assets <Assets.xcassets>] [--strings <Localizable.xcstrings>]

          Checks the catalog's rules (errors and warnings, see docs/architecture/catalog.md).
          --assets   also report images the catalog needs that have no <name>.imageset
          --strings  also report missing catalog.<id> and fact keys (warnings) and region.<name> keys (errors)

        Exit status: 0 no errors, 1 errors found, 2 bad usage or unreadable file.
        """

    struct Options: Equatable {
        var catalogPath: String
        var assetsPath: String?
        var stringsPath: String?
    }

    struct Report: Equatable {
        var lines: [String]
        var exitCode: Int32
    }

    /// Reads the command-line arguments (without the program name).
    static func parse(_ arguments: [String]) -> Options? {
        var catalog: String?
        var assets: String?
        var strings: String?
        var remaining = arguments[...]
        while let argument = remaining.popFirst() {
            switch argument {
            case "--assets":
                guard let value = remaining.popFirst() else { return nil }
                assets = value
            case "--strings":
                guard let value = remaining.popFirst() else { return nil }
                strings = value
            default:
                guard catalog == nil, !argument.hasPrefix("-") else { return nil }
                catalog = argument
            }
        }
        return catalog.map { Options(catalogPath: $0, assetsPath: assets, stringsPath: strings) }
    }

    /// Runs every requested check and builds the printed report.
    static func run(_ options: Options) -> Report {
        guard let data = FileManager.default.contents(atPath: options.catalogPath) else {
            return Report(lines: ["error: can't read \(options.catalogPath)"], exitCode: 2)
        }
        var issues = Catalog.lint(data)

        if let catalog = try? Catalog.decode(data) {
            if let assetsPath = options.assetsPath {
                issues += missingAssets(catalog, assetsPath: assetsPath)
            }
            if let stringsPath = options.stringsPath {
                issues += missingStrings(catalog, stringsPath: stringsPath)
            }
        }

        let errors = issues.filter { $0.severity == .error }.count
        let warnings = issues.count - errors
        let lines = issues.map(\.description) + ["catalog-lint: \(errors) error(s), \(warnings) warning(s)"]
        return Report(lines: lines, exitCode: errors > 0 ? 1 : 0)
    }

    /// Images the catalog needs that aren't in the asset catalog, as errors.
    static func missingAssets(_ catalog: Catalog, assetsPath: String) -> [CatalogIssue] {
        guard let present = imageSetNames(in: assetsPath) else {
            return [CatalogIssue(.error, at: "--assets", "can't read \(assetsPath)")]
        }
        return catalog.requiredAssetNames().subtracting(present).sorted().map {
            CatalogIssue(.error, at: "assets", "missing image '\($0)' (expected \($0).imageset)")
        }
    }

    /// Names of every `.imageset` in an asset catalog, including inside groups.
    static func imageSetNames(in assetsPath: String) -> Set<String>? {
        let root = URL(fileURLWithPath: assetsPath, isDirectory: true)
        guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else {
            return nil
        }
        var names = Set<String>()
        for case let url as URL in enumerator where url.pathExtension == "imageset" {
            names.insert(url.deletingPathExtension().lastPathComponent)
        }
        return names
    }

    /// Keys missing from the String Catalog. Display names and facts are warnings, because strings may trail
    /// new art. Region names (`region.<name>`) are errors: Screen 5 reads them to VoiceOver for every region a
    /// child can paint (SPEC-decorator §2.7).
    static func missingStrings(_ catalog: Catalog, stringsPath: String) -> [CatalogIssue] {
        guard let data = FileManager.default.contents(atPath: stringsPath),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let strings = json["strings"] as? [String: Any]
        else {
            return [CatalogIssue(.error, at: "--strings", "can't read a String Catalog at \(stringsPath)")]
        }
        let itemKeys =
            catalog.parts.map(\.nameKey) + catalog.colors.map(\.nameKey) + catalog.patterns.map(\.nameKey)
            + catalog.shines.map(\.nameKey) + catalog.stickers.map(\.nameKey) + catalog.scenes.map(\.nameKey)
            + catalog.avatars.map(\.nameKey)
        let needed = Set(itemKeys + catalog.factKeys)
        let regionKeys = Set(catalog.parts.flatMap(\.regions).map { "region.\($0)" })
        let missingRegions = regionKeys.subtracting(strings.keys).sorted().map {
            CatalogIssue(.error, at: "strings", "missing key '\($0)'")
        }
        let missingNames = needed.subtracting(strings.keys).sorted().map {
            CatalogIssue(.warning, at: "strings", "missing key '\($0)'")
        }
        return missingRegions + missingNames
    }
}
