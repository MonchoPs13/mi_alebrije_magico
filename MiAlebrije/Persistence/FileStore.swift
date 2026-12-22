import AlebrijeCore
import Foundation

/// The image files of saved alebrijes and photos, under a root folder: Application Support in the app, a temporary
/// folder in tests (PDF §7: "Images live as files"). Paths are relative to the root and come from `FileLayout`.
///
/// It's the app's answer to the core's `FileSteps`, so `SavePlan` drives it. Its methods are `async` and not tied to
/// any actor, so writing and deleting run in the background, off the main actor (PDF §8).
///
/// ```swift
/// let store = FileStore(root: try PersistenceController.applicationSupport())
/// try await store.write(png, to: FileLayout.thumbnail(alebrije: id))
/// ```
final class FileStore: FileSteps {
    /// The folder paths are relative to.
    let root: URL
    private let writer: any FileWriting

    /// Creates a store.
    /// - Parameters:
    ///   - root: The folder paths are relative to.
    ///   - writer: Does the actual writing; tests pass one that fails on purpose.
    init(root: URL, writer: any FileWriting = SystemFileWriter()) {
        self.root = root
        self.writer = writer
    }

    /// The file's location on disk.
    /// - Parameter path: A relative path such as `Thumbnails/<id>.png`.
    /// - Returns: Its URL under ``root``.
    func url(for path: String) -> URL {
        root.appending(path: path)
    }

    /// Whether a file is there.
    /// - Parameter path: Relative path.
    /// - Returns: `true` if it exists.
    func fileExists(_ path: String) async -> Bool {
        FileManager.default.fileExists(atPath: url(for: path).path(percentEncoded: false))
    }

    /// Writes a whole file atomically (a temporary file, then moved in place), creating its folder.
    /// - Parameters:
    ///   - data: The bytes.
    ///   - path: Relative path.
    /// - Throws: `StorageError.noSpace` when the disk is full, `.writeFailed` otherwise. A failed write leaves any
    ///   old file as it was.
    func write(_ data: Data, to path: String) async throws(StorageError) {
        do {
            try writer.write(data, to: url(for: path))
        } catch {
            throw StorageError.from(error)
        }
    }

    /// Deletes a file; one that's already gone is fine.
    /// - Parameter path: Relative path.
    /// - Throws: `StorageError.writeFailed` if it's there but can't be removed.
    func remove(_ path: String) async throws(StorageError) {
        do {
            try writer.remove(url(for: path))
        } catch {
            throw StorageError.from(error)
        }
    }

    /// Every file in `Thumbnails/` and `Photos/`, for the orphan cleanup. Missing folders count as empty; files
    /// elsewhere under the root (the database) are never listed.
    /// - Returns: Relative paths, sorted.
    func imageFiles() async -> [String] {
        var paths: [String] = []
        for folder in [FileLayout.thumbnailsFolder, FileLayout.photosFolder] {
            let names = try? FileManager.default.contentsOfDirectory(
                atPath: root.appending(path: folder).path(percentEncoded: false))
            paths += (names ?? []).map { "\(folder)/\($0)" }
        }
        return paths.sorted()
    }

    /// Deletes the `Thumbnails/` and `Photos/` folders ("Borrar todo"). The database file is never touched.
    /// - Throws: `StorageError.writeFailed` if a folder can't be removed.
    func removeImageFolders() async throws(StorageError) {
        for folder in [FileLayout.thumbnailsFolder, FileLayout.photosFolder] {
            do {
                try writer.remove(root.appending(path: folder))
            } catch {
                throw StorageError.from(error)
            }
        }
    }
}

/// The lowest level of writing files, so tests can make it fail ("disk full") or watch which thread it runs on.
protocol FileWriting: Sendable {
    /// Writes a file atomically, creating its folder.
    /// - Parameters:
    ///   - data: The bytes.
    ///   - url: Where.
    /// - Throws: The file system's error.
    func write(_ data: Data, to url: URL) throws
    /// Deletes a file or folder; one that isn't there is fine.
    /// - Parameter url: What.
    /// - Throws: The file system's error.
    func remove(_ url: URL) throws
}

/// Writes with `FileManager` and `Data.write(options: .atomic)`.
struct SystemFileWriter: FileWriting {
    func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    func remove(_ url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return }
        try FileManager.default.removeItem(at: url)
    }
}
