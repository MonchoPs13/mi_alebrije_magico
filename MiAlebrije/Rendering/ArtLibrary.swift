import AlebrijeCore
import SwiftUI
import UIKit
import os

/// Finds art by the names `AssetNames` derives from catalog IDs (PDF §9; [catalog doc](docs/architecture/catalog.md)).
///
/// Images live in `Art.xcassets`: placeholders drawn by `make placeholder-art` until the final art replaces them
/// by name. A name the catalog needs but the bundle lacks draws nothing; it's reported once in the debug log,
/// and `make catalog-check` catches it before release.
///
/// ```swift
/// if let line = ArtLibrary.app.image(AssetNames.lineArt(asset)) {
///     line.resizable()
/// }
/// ```
///
/// `@unchecked Sendable`: its only state is a `Bundle`, and `UIImage(named:in:with:)` is safe from any thread.
struct ArtLibrary: @unchecked Sendable {
    /// The app's art, in the main bundle.
    static let app = ArtLibrary(bundle: .main)

    private static let logger = Logger(subsystem: "com.example.mialebrije", category: "rendering")
    private static let reported = OSAllocatedUnfairLock(initialState: Set<String>())

    /// Where the asset catalog is.
    let bundle: Bundle

    /// Whether an image exists.
    /// - Parameter name: An asset name, such as `"head_jaguar_line"`.
    /// - Returns: `true` when the bundle has it; reports a missing one once.
    func has(_ name: String) -> Bool {
        uiImage(name) != nil
    }

    /// An image to draw in SwiftUI.
    /// - Parameter name: An asset name.
    /// - Returns: The image, or `nil` when it's missing (reported once).
    func image(_ name: String) -> Image? {
        has(name) ? Image(name, bundle: bundle) : nil
    }

    /// The UIKit image, for reading pixels (masks) or measuring. Safe off the main thread.
    /// - Parameter name: An asset name.
    /// - Returns: The image, or `nil` when it's missing (reported once).
    func uiImage(_ name: String) -> UIImage? {
        if let image = UIImage(named: name, in: bundle, with: nil) {
            return image
        }
        let isNew = Self.reported.withLock { $0.insert(name).inserted }
        if isNew {
            Self.logger.debug("Missing art: \(name, privacy: .public)")
        }
        return nil
    }
}
