import AlebrijeCore
import Foundation
import SwiftUI

/// Loads the bundled `catalog.json`: every part, color, pattern, sticker, scene and avatar the app offers
/// (PDF §6 "Content catalog"; [catalog doc](docs/architecture/catalog.md)).
///
/// The catalog is read once and reaches views through the environment:
///
/// ```swift
/// @Environment(\.catalog) private var catalog
/// let alebrije = catalog.resolve(config)
/// ```
enum CatalogLoader {
    /// Why the bundled catalog couldn't be read.
    enum LoadError: Error {
        /// `catalog.json` isn't in the bundle.
        case missing
        /// It couldn't be read from disk.
        case unreadable(any Error)
        /// It broke a catalog rule (`make catalog-check` explains which).
        case invalid(CatalogError)
    }

    /// Reads and checks `catalog.json` from a bundle.
    /// - Parameter bundle: Where to look; the app's own bundle by default.
    /// - Returns: The catalog.
    /// - Throws: ``LoadError``.
    static func load(from bundle: Bundle = .main) throws(LoadError) -> Catalog {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json") else { throw .missing }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw .unreadable(error)
        }
        do {
            return try Catalog.decode(data)
        } catch {
            throw .invalid(error)
        }
    }

    /// The app's catalog, read the first time it's needed.
    ///
    /// A broken bundled catalog is a build mistake, never something a child can cause, and the app can't draw
    /// anything without it, so the app stops with a message naming the problem. `CatalogLoaderTests` and
    /// `make catalog-check` make sure this never ships.
    static let app: Catalog = {
        do {
            return try load()
        } catch {
            fatalError("catalog.json can't be used (\(error)). Run `make catalog-check`.")
        }
    }()
}

extension EnvironmentValues {
    /// The content catalog. The app's bundled catalog unless a preview or test sets another.
    var catalog: Catalog {
        get { self[CatalogKey.self] }
        set { self[CatalogKey.self] = newValue }
    }
}

private struct CatalogKey: EnvironmentKey {
    static var defaultValue: Catalog { CatalogLoader.app }
}
