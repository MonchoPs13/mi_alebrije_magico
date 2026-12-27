import AlebrijeCore
import Foundation
import SwiftData

/// Opens the SwiftData store (PDF §8: "Create one ModelContainer at launch").
///
/// The app opens `Application Support/MiAlebrije.store` once at launch. If that fails, it shows a calm message and
/// **never deletes the store** to recover (SPEC-persistence §2.4). Tests and previews use an in-memory container.
enum PersistenceController {
    /// The schema every container uses.
    static var schema: Schema { Schema(versionedSchema: SchemaV1.self) }

    /// The folder that holds the store and the image folders: Application Support, created if needed.
    /// - Returns: The folder's URL.
    /// - Throws: A file system error if it can't be created.
    static func applicationSupport() throws -> URL {
        let folder = URL.applicationSupportDirectory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The app's container, in Application Support.
    /// - Returns: The container.
    /// - Throws: The SwiftData or file system error; Screen 1 then shows "¡Ups! Algo salió mal" with "Reintentar".
    static func makeContainer() throws -> ModelContainer {
        try makeContainer(at: applicationSupport().appending(path: FileLayout.storeFileName))
    }

    /// A container stored in a given file, with the migration plan; never synced to iCloud.
    /// - Parameter url: The store file.
    /// - Returns: The container.
    /// - Throws: The SwiftData error.
    static func makeContainer(at url: URL) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: configuration)
    }

    /// An empty container in memory, for tests.
    /// - Returns: The container.
    /// - Throws: The SwiftData error.
    static func inMemory() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: configuration)
    }

    /// A container in memory with one profile and one alebrije, for SwiftUI previews.
    @MainActor static let preview: ModelContainer = {
        do {
            let container = try inMemory()
            let profile = Profile(name: "Citlali", avatarID: "avatar_xolo")
            container.mainContext.insert(profile)
            let config = Alebrije.defaultConfig(catalog: CatalogLoader.app)
            let alebrije = Alebrije(name: "Chispa", configData: try ConfigCodec.encode(config), owner: profile)
            container.mainContext.insert(alebrije)
            return container
        } catch {
            fatalError("The preview container can't be made: \(error)")
        }
    }()
}
