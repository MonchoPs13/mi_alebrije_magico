import Foundation

/// The file side of a save or delete: image files by path relative to the storage root (``FileLayout``).
///
/// The app answers with its `FileStore`, whose `async` methods run off the main actor (PDF §8: "writing in a
/// background task"); core tests answer with a fake disk that can fail any step.
public protocol FileSteps: Sendable {
    /// Whether a file is there.
    /// - Parameter path: Relative path.
    /// - Returns: `true` if it exists.
    func fileExists(_ path: String) async -> Bool
    /// Writes a whole file atomically: a failed write leaves any old file as it was.
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - path: Relative path; folders are created.
    /// - Throws: A ``StorageError``.
    func write(_ data: Data, to path: String) async throws(StorageError)
    /// Deletes a file. A file that isn't there is fine.
    /// - Parameter path: Relative path.
    /// - Throws: A ``StorageError``.
    func remove(_ path: String) async throws(StorageError)
}

/// The database side: rows are changed in memory first (staged), then saved in one go.
///
/// The app answers with its SwiftData model context (`save()` and `rollback()`); core tests use a fake.
public protocol RowSteps {
    /// Saves every staged row change.
    /// - Throws: A ``StorageError``.
    func save() throws(StorageError)
    /// Throws away staged row changes after a failure, so memory matches what's saved.
    func discardChanges()
}

/// The order of every save and delete, and what to undo when a step fails (PDF §12 "Data safety": atomic saves;
/// SPEC-persistence §2.3).
///
/// **Saving goes file first, then the row.** **Deleting goes row first, then the files.** Either way, if the app is
/// killed in the middle, what's left is a file without a row, which the next launch's cleanup (``OrphanFinder``)
/// removes. Never a row pointing to a missing image.
///
/// Row changes are passed as a `stage` closure that the plan calls only after the files are in place, so a failed
/// file step never leaves staged rows behind. The plan runs on the caller's actor (`isolation`), so `stage` and the
/// row steps stay with the model context on the main actor, while file steps hop off it.
///
/// ```swift
/// try await SavePlan.saveAlebrije(thumbnail: png, at: FileLayout.thumbnail(alebrije: id), files: store, rows: rows) {
///     context.insert(alebrije)
/// }
/// ```
public enum SavePlan {
    /// Saves an alebrije (new or updated) with its thumbnail. Also used to create a profile and save its first
    /// alebrije in one step: `stage` inserts both, so if anything fails neither is kept (PDF §7, guest mode).
    ///
    /// On an update, the thumbnail file is replaced before the row: if the row then fails, the newer picture stays
    /// with the older design until the next save (SPEC-persistence §2.3, the one accepted exception). A new
    /// thumbnail whose row fails is deleted again.
    /// - Parameters:
    ///   - thumbnail: The PNG.
    ///   - path: Where it goes, `FileLayout.thumbnail(alebrije:)`.
    ///   - files: The file system.
    ///   - rows: The database.
    ///   - isolation: The caller's actor, where rows are staged and saved.
    ///   - stage: Inserts or updates the rows, without saving.
    /// - Throws: The ``StorageError`` of the step that failed, after undoing what was done.
    public static func saveAlebrije(
        thumbnail: Data,
        at path: String,
        files: some FileSteps,
        rows: some RowSteps,
        isolation: isolated (any Actor)? = #isolation,
        stage: () -> Void
    ) async throws(StorageError) {
        let replacesFile = await files.fileExists(path)
        try await files.write(thumbnail, to: path)
        stage()
        do {
            try rows.save()
        } catch {
            rows.discardChanges()
            if !replacesFile { try? await files.remove(path) }
            throw StorageError.from(error)
        }
    }

    /// Saves a photo: the image and its thumbnail, then the row. If any step fails, the files written so far are
    /// deleted, so nothing is half saved.
    /// - Parameters:
    ///   - image: The JPEG photo.
    ///   - imagePath: `FileLayout.photo(_:)`.
    ///   - thumbnail: The small JPEG.
    ///   - thumbnailPath: `FileLayout.photoThumbnail(_:)`.
    ///   - files: The file system.
    ///   - rows: The database.
    ///   - isolation: The caller's actor, where rows are staged and saved.
    ///   - stage: Inserts the row, without saving.
    /// - Throws: The ``StorageError`` of the step that failed, after undoing what was done.
    public static func savePhoto(
        image: Data,
        at imagePath: String,
        thumbnail: Data,
        at thumbnailPath: String,
        files: some FileSteps,
        rows: some RowSteps,
        isolation: isolated (any Actor)? = #isolation,
        stage: () -> Void
    ) async throws(StorageError) {
        try await files.write(image, to: imagePath)
        do {
            try await files.write(thumbnail, to: thumbnailPath)
        } catch {
            try? await files.remove(imagePath)
            throw StorageError.from(error)
        }
        stage()
        do {
            try rows.save()
        } catch {
            rows.discardChanges()
            try? await files.remove(imagePath)
            try? await files.remove(thumbnailPath)
            throw StorageError.from(error)
        }
    }

    /// Deletes rows, then their files: an alebrije and its thumbnail, a photo and its two images, a profile with
    /// everything it owns, or everything ("Borrar todo").
    ///
    /// If the rows can't be saved, nothing changes. Once they're gone the delete has happened: a file that can't be
    /// removed is left for the next launch's cleanup rather than reported to the child.
    /// - Parameters:
    ///   - paths: The files the deleted rows own.
    ///   - files: The file system.
    ///   - rows: The database.
    ///   - isolation: The caller's actor, where rows are staged and saved.
    ///   - stage: Deletes the rows, without saving.
    /// - Returns: Paths that couldn't be removed (cleanup will).
    /// - Throws: The ``StorageError`` of the row step, with nothing changed.
    @discardableResult
    public static func delete(
        files paths: [String],
        from files: some FileSteps,
        rows: some RowSteps,
        isolation: isolated (any Actor)? = #isolation,
        stage: () -> Void
    ) async throws(StorageError) -> [String] {
        stage()
        do {
            try rows.save()
        } catch {
            rows.discardChanges()
            throw StorageError.from(error)
        }
        var leftOver: [String] = []
        for path in paths {
            do {
                try await files.remove(path)
            } catch {
                leftOver.append(path)
            }
        }
        return leftOver
    }
}
