// swift-tools-version: 6.0
// AlebrijeCore: the Foundation-only rules of Mi Alebrije Mágico.
// See SPEC-core-domain.md and docs/modules/core-domain.md.

import PackageDescription

let package = Package(
    name: "AlebrijeCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "AlebrijeCore", targets: ["AlebrijeCore"]),
        .executable(name: "catalog-lint", targets: ["catalog-lint"]),
        .executable(name: "color-assets", targets: ["color-assets"]),
    ],
    targets: [
        .target(
            name: "AlebrijeCore",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .executableTarget(
            name: "catalog-lint",
            dependencies: ["AlebrijeCore"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .executableTarget(
            name: "color-assets",
            dependencies: ["AlebrijeCore"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "ColorAssetsTests",
            dependencies: ["color-assets"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "CatalogLintTests",
            dependencies: ["catalog-lint"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "AlebrijeCoreTests",
            dependencies: ["AlebrijeCore"],
            resources: [.copy("Fixtures")],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
    ]
)
