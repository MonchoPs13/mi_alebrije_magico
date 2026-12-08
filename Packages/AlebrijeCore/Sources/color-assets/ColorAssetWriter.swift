import AlebrijeCore
import Foundation

/// Generates the app's asset-catalog color sets from ``ColorToken`` (ADR 0009).
///
/// Output, relative to the `Assets.xcassets` folder:
/// - `Contents.json` (the catalog itself)
/// - `Colors/Contents.json` and one `Colors/<token>.colorset/Contents.json` per token
/// - `AccentColor.colorset/Contents.json`, set to `marigold`
///
/// The JSON uses Xcode's own layout (`"key" : value`, sorted keys, two-space indent), so opening the
/// catalog in Xcode doesn't rewrite the files. Files are only written when their content changes, and
/// color sets in `Colors/` that no longer match a token are removed.
enum ColorAssetWriter {
    static let usage = """
        usage: color-assets <path/to/Assets.xcassets>

        Writes one color set per ColorToken into <catalog>/Colors/, plus AccentColor (marigold).
        Generated files must not be edited by hand; change ColorToken and run `make color-assets`.
        """

    /// What a run changed, as paths relative to the catalog.
    struct Report: Equatable {
        var written: [String] = []
        var removed: [String] = []
    }

    /// The folder for the generated color sets, relative to the catalog.
    static let colorsFolder = "Colors"

    /// Every generated file: relative path → content.
    static func files(for tokens: [ColorToken] = ColorToken.allCases) -> [String: String] {
        var files = [
            "Contents.json": folderJSON,
            "\(colorsFolder)/Contents.json": folderJSON,
            "AccentColor.colorset/Contents.json": colorSetJSON(.marigold),
        ]
        for token in tokens {
            files["\(colorsFolder)/\(token.rawValue).colorset/Contents.json"] = colorSetJSON(token)
        }
        return files
    }

    /// `Contents.json` for a folder or the catalog root.
    static let folderJSON = """
        {
          "info" : {
            "author" : "xcode",
            "version" : 1
          }
        }

        """

    /// `Contents.json` for one color set: sRGB, opaque, one appearance (the app is always dark).
    static func colorSetJSON(_ token: ColorToken) -> String {
        func component(_ shift: UInt32) -> String {
            let value = (token.rgb >> shift) & 0xFF
            let digits = String(value, radix: 16, uppercase: true)
            return "0x" + (digits.count == 1 ? "0" + digits : digits)
        }
        return """
            {
              "colors" : [
                {
                  "color" : {
                    "color-space" : "srgb",
                    "components" : {
                      "alpha" : "1.000",
                      "blue" : "\(component(0))",
                      "green" : "\(component(8))",
                      "red" : "\(component(16))"
                    }
                  },
                  "idiom" : "universal"
                }
              ],
              "info" : {
                "author" : "xcode",
                "version" : 1
              }
            }

            """
    }

    /// Writes the files into `catalog`, creating folders as needed.
    /// - Parameter catalog: The `Assets.xcassets` folder.
    /// - Returns: The files written (new or changed) and the stale color sets removed.
    /// - Throws: Any file-system error.
    static func write(to catalog: URL) throws -> Report {
        let manager = FileManager.default
        var report = Report()
        for (path, content) in files().sorted(by: { $0.key < $1.key }) {
            let url = catalog.appendingPathComponent(path)
            let data = Data(content.utf8)
            if manager.contents(atPath: url.path) == data { continue }
            try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            report.written.append(path)
        }
        let expected = Set(ColorToken.allCases.map { "\($0.rawValue).colorset" })
        let colors = catalog.appendingPathComponent(colorsFolder)
        for name in try manager.contentsOfDirectory(atPath: colors.path).sorted()
        where name.hasSuffix(".colorset") && !expected.contains(name) {
            try manager.removeItem(at: colors.appendingPathComponent(name))
            report.removed.append("\(colorsFolder)/\(name)")
        }
        return report
    }
}
