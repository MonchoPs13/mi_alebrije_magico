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

    /// For a guest who decides to save (PDF §7): creates the profile and saves the alebrije in one step. If the save
    /// fails, the new profile isn't kept either.
    /// - Parameters:
    ///   - name: The child's name, checked like ``createProfile(name:avatarID:now:)``.
    ///   - avatarID: Catalog ID of the avatar.
    ///   - alebrijeID: The alebrije's identity.
    ///   - config: Its design.
    ///   - alebrijeName: Its name.
    ///   - thumbnailPNG: Its 512 × 512 thumbnail.
    ///   - now: The time.
    /// - Returns: The new profile and alebrije.
    /// - Throws: ``ProfileError``; a failed save is `.storage`.
    func createProfileAndSave(
        name: String,
        avatarID: String,
        alebrijeID: UUID,
        config: AlebrijeConfig,
        alebrijeName: String,
        thumbnailPNG: Data,
        now: Date = .now
    ) async throws(ProfileError) -> (profile: Profile, alebrije: Alebrije) {
        let profile = try newProfile(name: name, avatarID: avatarID, now: now)
        do {
            let configData = try Self.encode(config)
            let alebrije = Alebrije(id: alebrijeID, name: alebrijeName, configData: configData, owner: nil, now: now)
            try await SavePlan.saveAlebrije(
                thumbnail: thumbnailPNG, at: alebrije.thumbnailPath, files: files, rows: ContextRows(context)
            ) {
                context.insert(profile)
                context.insert(alebrije)
                alebrije.owner = profile
            }
            return (profile, alebrije)
        } catch {
            throw .storage(StorageError.from(error))
        }
    }

    // MARK: - Alebrijes

    /// Saves an alebrije: creates it, or updates the one with this `id`, so tapping ¡Guardar! twice never makes a
    /// copy (PDF §5 Screen 6). The thumbnail is written first, then the row.
    /// - Parameters:
    ///   - id: The alebrije's identity: the workshop draft keeps it between saves.
    ///   - config: The design.
    ///   - name: The name (checked by the screen).
    ///   - thumbnailPNG: The 512 × 512 thumbnail, encoded off the main actor (`ImageEncoding.png`).
    ///   - owner: The profile, used when it's new.
    ///   - now: The time.
    /// - Returns: The saved alebrije.
    /// - Throws: A ``StorageError``; then nothing changed, except the accepted thumbnail exception of an update.
    @discardableResult
    func saveAlebrije(
        id: UUID,
        config: AlebrijeConfig,
        name: String,
        thumbnailPNG: Data,
        owner: Profile,
        now: Date = .now
    ) async throws(StorageError) -> Alebrije {
        let configData = try Self.encode(config)
        let existing = try fetchAlebrije(id)
        // The owner is set only when staging: linking a new object to a saved profile inserts it into the context
        // at once, and a failed file write would leave it there for the next save.
        let alebrije = existing ?? Alebrije(id: id, name: name, configData: configData, owner: nil, now: now)
        try await SavePlan.saveAlebrije(
            thumbnail: thumbnailPNG, at: alebrije.thumbnailPath, files: files, rows: ContextRows(context)
        ) {
            if existing == nil {
                context.insert(alebrije)
                alebrije.owner = owner
            } else {
                alebrije.name = name
                alebrije.configData = configData
                alebrije.updatedAt = now
            }
        }
        return alebrije
    }

    /// Deletes an alebrije, then its thumbnail. Its photos stay (PDF §5 Screen 8).
    /// - Parameter alebrije: The alebrije.
    /// - Throws: A ``StorageError`` if the row couldn't be deleted; then nothing changed.
    func delete(_ alebrije: Alebrije) async throws(StorageError) {
        try await SavePlan.delete(files: [alebrije.thumbnailPath], from: files, rows: ContextRows(context)) {
            context.delete(alebrije)
        }
    }

    // MARK: - Photos

    /// Saves a photo: both images first, then the row (PDF §5 Screen 7).
    /// - Parameters:
    ///   - jpeg: The 1080 × 1440 photo (`ImageEncoding.jpeg`).
    ///   - thumbnailJPEG: The 480 × 640 thumbnail.
    ///   - alebrijeName: The alebrije's name, kept with the photo.
    ///   - sceneID: Catalog ID of the background.
    ///   - owner: The profile.
    ///   - now: When it was taken.
    /// - Returns: The saved photo.
    /// - Throws: A ``StorageError``; then no file and no row are left.
    @discardableResult
    func savePhoto(
        jpeg: Data,
        thumbnailJPEG: Data,
        alebrijeName: String,
        sceneID: String,
        owner: Profile,
        now: Date = .now
    ) async throws(StorageError) -> Photo {
        // The owner is set only when staging (see saveAlebrije).
        let photo = Photo(alebrijeName: alebrijeName, sceneID: sceneID, owner: nil, now: now)
        try await SavePlan.savePhoto(
            image: jpeg, at: photo.imagePath, thumbnail: thumbnailJPEG, at: photo.thumbnailPath, files: files,
            rows: ContextRows(context)
        ) {
            context.insert(photo)
            photo.owner = owner
        }
        return photo
    }

    /// Deletes a photo, then its two images.
    /// - Parameter photo: The photo.
    /// - Throws: A ``StorageError`` if the row couldn't be deleted; then nothing changed.
    func delete(_ photo: Photo) async throws(StorageError) {
        try await SavePlan.delete(
            files: [photo.imagePath, photo.thumbnailPath], from: files, rows: ContextRows(context)
        ) {
            context.delete(photo)
        }
    }

    // MARK: - Everything

    /// Screen 9 "Borrar todo": every row, then the two image folders. The store file itself stays.
    /// - Throws: A ``StorageError`` if the rows couldn't be deleted; then nothing changed.
    func deleteEverything() async throws(StorageError) {
        let photos: [Photo]
        let alebrijes: [Alebrije]
        let profiles: [Profile]
        do {
            photos = try context.fetch(FetchDescriptor<Photo>())
            alebrijes = try context.fetch(FetchDescriptor<Alebrije>())
            profiles = try context.fetch(FetchDescriptor<Profile>())
        } catch {
            throw StorageError.from(error)
        }
        try await SavePlan.delete(files: [], from: files, rows: ContextRows(context)) {
            for photo in photos { context.delete(photo) }
            for alebrije in alebrijes { context.delete(alebrije) }
            for profile in profiles { context.delete(profile) }
        }
        try? await files.removeImageFolders()
    }

    /// At launch: deletes image files that no row owns, left by a save or delete the app didn't finish (PDF §12).
    /// Only `Thumbnails/` and `Photos/` are looked at, never the store; if the rows can't be read, nothing is deleted.
    /// - Returns: How many files were deleted.
    @discardableResult
    func cleanUpOrphans() async -> Int {
        let onDisk = await files.imageFiles()
        guard
            let alebrijes = try? context.fetch(FetchDescriptor<Alebrije>()),
            let photos = try? context.fetch(FetchDescriptor<Photo>())
        else { return 0 }
        let orphans = OrphanFinder.orphans(
            onDisk: onDisk, alebrijeIDs: Set(alebrijes.map(\.id)), photoIDs: Set(photos.map(\.id)))
        for path in orphans {
            try? await files.remove(path)
        }
        return orphans.count
    }

    // MARK: - Reading

    /// The profile with this ID, or `nil` once it's deleted.
    /// - Parameter id: The profile's ID, as `AppSession` keeps it.
    /// - Returns: The profile.
    /// - Throws: ``StorageError`` when the store can't be read.
    func profile(_ id: UUID) throws(StorageError) -> Profile? {
        var fetch = FetchDescriptor<Profile>(predicate: #Predicate { $0.id == id })
        fetch.fetchLimit = 1
        do {
            return try context.fetch(fetch).first
        } catch {
            throw StorageError.from(error)
        }
    }

    /// How many profiles exist, for the launch routing (PDF §5 Screen 1).
    /// - Returns: The count.
    /// - Throws: ``StorageError`` when the store can't be read.
    func profileCount() throws(StorageError) -> Int {
        do {
            return try context.fetchCount(FetchDescriptor<Profile>())
        } catch {
            throw StorageError.from(error)
        }
    }

    // MARK: - Helpers

    private func fetchAlebrije(_ id: UUID) throws(StorageError) -> Alebrije? {
        var fetch = FetchDescriptor<Alebrije>(predicate: #Predicate { $0.id == id })
        fetch.fetchLimit = 1
        do {
            return try context.fetch(fetch).first
        } catch {
            throw StorageError.from(error)
        }
    }

    private static func encode(_ config: AlebrijeConfig) throws(StorageError) -> Data {
        do {
            return try ConfigCodec.encode(config)
        } catch {
            throw .writeFailed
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
