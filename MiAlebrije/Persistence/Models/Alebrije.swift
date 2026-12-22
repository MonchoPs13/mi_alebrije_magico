import AlebrijeCore
import Foundation
import SwiftData
import os

extension SchemaV1 {
    /// A saved alebrije: its name, its design as JSON and the path of its thumbnail (PDF §7).
    ///
    /// The design is stored as `AlebrijeConfig` JSON written by `ConfigCodec` ([ADR 0004](docs/adr/0004-config-as-json-blob.md)),
    /// never as a picture. Read it with ``config``.
    @Model
    final class Alebrije {
        /// Identity; also names the thumbnail file.
        @Attribute(.unique) var id: UUID
        /// The name, 1–15 letters.
        var name: String
        /// The design, as `ConfigCodec` JSON.
        var configData: Data
        /// The thumbnail, relative to Application Support: `FileLayout.thumbnail(alebrije:)`.
        var thumbnailPath: String
        /// When it was first saved.
        var createdAt: Date
        /// When it was last saved; the gallery shows the newest first.
        var updatedAt: Date
        /// The profile it belongs to.
        var owner: Profile?

        /// Creates an alebrije row. `Library.saveAlebrije` encodes the design and writes the thumbnail first.
        /// - Parameters:
        ///   - id: Identity.
        ///   - name: The name.
        ///   - configData: The design from `ConfigCodec.encode`.
        ///   - owner: The profile.
        ///   - now: The creation time.
        init(id: UUID = UUID(), name: String, configData: Data, owner: Profile?, now: Date = .now) {
            self.id = id
            self.name = name
            self.configData = configData
            self.thumbnailPath = FileLayout.thumbnail(alebrije: id)
            self.createdAt = now
            self.updatedAt = now
            self.owner = owner
        }

        /// The design. Data that can't be read (damaged, or from a newer app) gives the catalog's default alebrije
        /// and a debug log line, never a crash (PDF §7).
        var config: AlebrijeConfig {
            do {
                return try ConfigCodec.decode(configData)
            } catch {
                let reason = String(describing: error)
                Self.logger.error(
                    "Alebrije \(self.id.uuidString, privacy: .public) has an unreadable design: \(reason, privacy: .public)"
                )
                return Self.defaultConfig(catalog: CatalogLoader.app)
            }
        }

        /// The catalog's default alebrije: the default part of every slot.
        /// - Parameter catalog: The catalog.
        /// - Returns: A design with no decoration.
        static func defaultConfig(catalog: Catalog) -> AlebrijeConfig {
            AlebrijeConfig(
                headID: catalog.defaultPartID(for: .head),
                bodyID: catalog.defaultPartID(for: .body),
                wingsID: catalog.defaultPartID(for: .wings),
                tailID: catalog.defaultPartID(for: .tail))
        }

        private static let logger = Logger(subsystem: "com.example.mialebrije", category: "persistence")
    }
}
