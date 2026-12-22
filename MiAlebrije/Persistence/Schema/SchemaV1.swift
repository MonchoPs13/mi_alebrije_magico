import Foundation
import SwiftData

/// The first version of the saved data (PDF §7): profiles, alebrijes and photos.
///
/// The models are nested in the schema so that a later `SchemaV2` can hold changed copies side by side for a
/// migration ([guide](docs/guides/change-the-data-model.md#changing-the-swiftdata-models)). The app uses them through
/// the type aliases below, so screens never name a schema version.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [Profile.self, Alebrije.self, Photo.self]
    }
}

/// A child's profile. See ``SchemaV1/Profile``.
typealias Profile = SchemaV1.Profile
/// A saved alebrije. See ``SchemaV1/Alebrije``.
typealias Alebrije = SchemaV1.Alebrije
/// A saved photo. See ``SchemaV1/Photo``.
typealias Photo = SchemaV1.Photo

/// How saved data moves between schema versions. Empty until the first change (SPEC-persistence §2.1).
enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
