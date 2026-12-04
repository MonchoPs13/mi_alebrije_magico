import Foundation

/// Entry point: `swift run --package-path Packages/AlebrijeCore catalog-lint <catalog.json> …` or `make catalog-check`.
@main
struct CatalogLintCommand {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments.contains("--help") || arguments.contains("-h") {
            print(CatalogLinter.usage)
            return
        }
        guard let options = CatalogLinter.parse(arguments) else {
            FileHandle.standardError.write(Data((CatalogLinter.usage + "\n").utf8))
            exit(2)
        }
        let report = CatalogLinter.run(options)
        for line in report.lines {
            print(line)
        }
        exit(report.exitCode)
    }
}
