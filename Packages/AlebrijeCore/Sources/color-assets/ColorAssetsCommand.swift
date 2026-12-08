import Foundation

/// Entry point: `make color-assets`, or
/// `swift run --package-path Packages/AlebrijeCore color-assets MiAlebrije/Resources/Assets.xcassets`.
@main
struct ColorAssetsCommand {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        guard arguments.count == 1, !arguments[0].hasPrefix("-") else {
            let wantsHelp = arguments.contains("--help") || arguments.contains("-h")
            if wantsHelp {
                print(ColorAssetWriter.usage)
                return
            }
            FileHandle.standardError.write(Data((ColorAssetWriter.usage + "\n").utf8))
            exit(2)
        }
        do {
            let report = try ColorAssetWriter.write(to: URL(fileURLWithPath: arguments[0]))
            for path in report.written { print("wrote   \(path)") }
            for path in report.removed { print("removed \(path)") }
            print("color-assets: \(report.written.count) written, \(report.removed.count) removed")
        } catch {
            FileHandle.standardError.write(Data("color-assets: \(error)\n".utf8))
            exit(1)
        }
    }
}
