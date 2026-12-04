// Prints line coverage for the AlebrijeCore library and fails below a threshold.
// Usage: swift scripts/coverage-check.swift <codecov.json> <minimum percent>
// Called by `make core-coverage` (SPEC-core-domain.md §8: ≥ 90 %).

import Foundation

let arguments = CommandLine.arguments
guard arguments.count == 3, let minimum = Double(arguments[2]),
    let data = FileManager.default.contents(atPath: arguments[1]),
    let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
    let exports = root["data"] as? [[String: Any]],
    let files = exports.first?["files"] as? [[String: Any]]
else {
    FileHandle.standardError.write(Data("usage: coverage-check.swift <codecov.json> <minimum percent>\n".utf8))
    exit(2)
}

var rows: [(name: String, covered: Int, count: Int)] = []
for file in files {
    guard let name = file["filename"] as? String, name.contains("/Sources/AlebrijeCore/"),
        let summary = file["summary"] as? [String: Any],
        let lines = summary["lines"] as? [String: Any],
        let count = lines["count"] as? Int, let covered = lines["covered"] as? Int
    else { continue }
    let short = name.components(separatedBy: "/Sources/AlebrijeCore/").last ?? name
    rows.append((short, covered, count))
}

let totalCount = rows.reduce(0) { $0 + $1.count }
let totalCovered = rows.reduce(0) { $0 + $1.covered }
guard totalCount > 0 else {
    print("coverage: no AlebrijeCore sources found in the report")
    exit(1)
}

func percent(_ covered: Int, _ count: Int) -> String {
    String(format: "%6.2f %%", count == 0 ? 100 : Double(covered) * 100 / Double(count))
}

for row in rows.sorted(by: { $0.name < $1.name }) {
    print("\(percent(row.covered, row.count))  \(row.name)")
}
let total = Double(totalCovered) * 100 / Double(totalCount)
print(String(format: "TOTAL %.2f %% of %d lines (minimum %.0f %%)", total, totalCount, minimum))
exit(total >= minimum ? 0 : 1)
