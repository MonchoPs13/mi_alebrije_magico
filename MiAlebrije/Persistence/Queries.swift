import Foundation
import SwiftData

/// The fetches screens use, so every list sorts the same way (SPEC-persistence §2.3; PDF §8: lists filtered by the
/// active profile).
///
/// ```swift
/// @Query(Queries.profiles) private var profiles: [Profile]
/// ```
enum Queries {
    /// Every profile, the most recently used first ("¿Quién juega?").
    static var profiles: FetchDescriptor<Profile> {
        FetchDescriptor(sortBy: [SortDescriptor(\.lastUsedAt, order: .reverse)])
    }

    /// A profile's alebrijes, the most recently saved first (Mi Galería).
    /// - Parameter profileID: The profile's `id`.
    /// - Returns: The fetch.
    static func alebrijes(of profileID: UUID) -> FetchDescriptor<Alebrije> {
        FetchDescriptor(
            predicate: #Predicate { $0.owner?.id == profileID },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
    }

    /// A profile's photos, the newest first (Mis fotos).
    /// - Parameter profileID: The profile's `id`.
    /// - Returns: The fetch.
    static func photos(of profileID: UUID) -> FetchDescriptor<Photo> {
        FetchDescriptor(
            predicate: #Predicate { $0.owner?.id == profileID },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
    }

    /// The profile whose name folds to `nameKey`, to refuse a duplicate ("Sofía" and "sofia").
    /// - Parameter nameKey: `NameValidator.fold(name)`.
    /// - Returns: The fetch.
    static func profile(nameKey: String) -> FetchDescriptor<Profile> {
        FetchDescriptor(predicate: #Predicate { $0.nameKey == nameKey })
    }
}
