import AlebrijeCore
import Foundation
import Observation
import SwiftData

/// The one way to change saved data: profiles, alebrijes, photos and their image files (SPEC-persistence §2.3).
///
/// Screens **read** with `@Query` and `Queries`, and **change** only through `Library`, which applies the PDF's rules
/// (name rules, 6 profiles at most) and runs every save and delete through the core's `SavePlan`, so files and rows
/// never get out of step. Created once at launch and handed to screens through the environment:
///
/// ```swift
/// @Environment(Library.self) private var library
/// let profile = try library.createProfile(name: name, avatarID: avatarID)
/// ```
@MainActor
@Observable
final class Library {
    /// Why a profile couldn't be created.
    enum ProfileError: Error, Equatable {
        /// The name broke a rule.
        case name(NameValidator.Failure)
        /// There are already 6 profiles (PDF §5 Screen 2).
        case limitReached
        /// Saving failed.
        case storage(StorageError)

        /// The String Catalog key of the message to show.
        var messageKey: String {
            switch self {
            case .name(let failure): failure.messageKey
            case .limitReached: "profile.error.limit"
            case .storage(let error): error.messageKey
            }
        }
    }

    /// The database.
    let container: ModelContainer
    /// The image files.
    let files: FileStore
    private let validator: NameValidator

    /// The context every change goes through: the container's main context, which `@Query` reads too.
    var context: ModelContext { container.mainContext }

    /// Creates the library.
    /// - Parameters:
    ///   - container: The database.
    ///   - files: The image files, under the same folder as the store.
    ///   - validator: The name rules; ``bundledValidator()`` in the app.
    init(container: ModelContainer, files: FileStore, validator: NameValidator) {
        self.container = container
        self.files = files
        self.validator = validator
    }

    /// The name rules with the app's blocked-words list (`blocked-words.txt`).
    /// - Returns: The validator. An unreadable list blocks nothing and is a build mistake that tests catch.
    nonisolated static func bundledValidator() -> NameValidator {
        let text = Bundle.main.url(forResource: "blocked-words", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        return NameValidator(blockedWords: BlockedWords.parse(text ?? ""))
    }

    // MARK: - Profiles

    /// Creates a profile (PDF §5 Screen 2).
    /// - Parameters:
    ///   - name: What the child typed; it's cleaned (`NameValidator.sanitize`).
    ///   - avatarID: Catalog ID of the avatar.
    ///   - now: The creation time.
    /// - Returns: The saved profile.
    /// - Throws: ``ProfileError``: a name rule (empty, already taken ignoring case and accents, blocked word), the
    ///   6-profile limit, or a storage failure.
    @discardableResult
    func createProfile(name: String, avatarID: String, now: Date = .now) throws(ProfileError) -> Profile {
        let profile = try newProfile(name: name, avatarID: avatarID, now: now)
        context.insert(profile)
        do {
            try ContextRows(context).save()
        } catch {
            context.rollback()
            throw .storage(StorageError.from(error))
        }
        return profile
    }

    /// Records that a profile was picked, so "¿Quién juega?" lists it first.
    /// - Parameters:
    ///   - profile: The profile.
    ///   - now: The time.
    /// - Throws: A ``StorageError``.
    func markUsed(_ profile: Profile, now: Date = .now) throws(StorageError) {
        profile.lastUsedAt = now
        do {
            try ContextRows(context).save()
        } catch {
            context.rollback()
            throw StorageError.from(error)
        }
    }

    /// Deletes a profile with its alebrijes and photos, then all their image files.
    /// - Parameter profile: The profile.
    /// - Throws: A ``StorageError`` if the rows couldn't be deleted; then nothing changed.
    func delete(_ profile: Profile) async throws(StorageError) {
        let paths =
            profile.alebrijes.map(\.thumbnailPath) + profile.photos.flatMap { [$0.imagePath, $0.thumbnailPath] }
        try await SavePlan.delete(files: paths, from: files, rows: ContextRows(context)) {
            context.delete(profile)
        }
    }

    /// Checks the name and the limit, and makes a profile without inserting it.
    func newProfile(name: String, avatarID: String, now: Date) throws(ProfileError) -> Profile {
        let existing: [Profile]
        do {
            existing = try context.fetch(FetchDescriptor<Profile>())
        } catch {
            throw .storage(StorageError.from(error))
        }
        guard ProfileRules.canCreate(count: existing.count) else { throw .limitReached }
        switch validator.validate(name, maxLength: NameValidator.Limits.profile, existingNames: existing.map(\.name)) {
        case .success(let cleaned):
            return Profile(name: cleaned, avatarID: avatarID, now: now)
        case .failure(let failure):
            throw .name(failure)
        }
    }
}

/// The SwiftData side of `SavePlan`: save staged changes, or throw them away.
struct ContextRows: RowSteps {
    let context: ModelContext

    init(_ context: ModelContext) {
        self.context = context
    }

    func save() throws(StorageError) {
        do {
            try context.save()
        } catch {
            throw StorageError.from(error)
        }
    }

    func discardChanges() {
        context.rollback()
    }
}
