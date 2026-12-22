import AlebrijeCore
import Foundation
import Testing
import os

@testable import MiAlebrije

/// A folder of its own for each test; call ``delete()`` in a `defer`.
struct TemporaryFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "persistence-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func delete() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// A writer that reports a full disk, the way iOS does.
struct FullDiskWriter: FileWriting {
    func write(_ data: Data, to url: URL) throws {
        throw NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
    }

    func remove(_ url: URL) throws {}
}

/// A writer that remembers whether it ran on the main thread.
final class ThreadRecordingWriter: FileWriting {
    let ranOnMainThread = OSAllocatedUnfairLock<Bool?>(initialState: nil)

    func write(_ data: Data, to url: URL) throws {
        let isMain = Thread.isMainThread
        ranOnMainThread.withLock { $0 = isMain }
        try SystemFileWriter().write(data, to: url)
    }

    func remove(_ url: URL) throws {
        try SystemFileWriter().remove(url)
    }
}

@Suite("File store")
struct FileStoreTests {
    static let path = FileLayout.thumbnail(alebrije: UUID())

    @Test("Write creates the folder; overwrite replaces; remove deletes; a missing file is fine")
    func writeOverwriteRemove() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let store = FileStore(root: folder.url)
        try await store.write(Data([1, 2]), to: Self.path)
        #expect(try Data(contentsOf: store.url(for: Self.path)) == Data([1, 2]))
        #expect(await store.fileExists(Self.path))

        try await store.write(Data([3]), to: Self.path)
        #expect(try Data(contentsOf: store.url(for: Self.path)) == Data([3]))

        try await store.remove(Self.path)
        #expect(await !store.fileExists(Self.path))
        try await store.remove(Self.path)
    }

    @Test("The listing covers both image folders and never the database")
    func listing() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let store = FileStore(root: folder.url)
        let photoID = UUID()
        try await store.write(Data([1]), to: Self.path)
        try await store.write(Data([1]), to: FileLayout.photo(photoID))
        try await store.write(Data([1]), to: FileLayout.photoThumbnail(photoID))
        try Data([1]).write(to: folder.url.appending(path: FileLayout.storeFileName))

        let expected = [Self.path, FileLayout.photo(photoID), FileLayout.photoThumbnail(photoID)].sorted()
        #expect(await store.imageFiles() == expected)

        try await store.removeImageFolders()
        #expect(await store.imageFiles().isEmpty)
        #expect(
            FileManager.default.fileExists(
                atPath: folder.url.appending(path: FileLayout.storeFileName).path(percentEncoded: false)))
    }

    @Test("An empty root lists nothing")
    func emptyRoot() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        #expect(await FileStore(root: folder.url).imageFiles().isEmpty)
    }

    @Test("A full disk gives noSpace and leaves no file")
    func fullDisk() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let store = FileStore(root: folder.url, writer: FullDiskWriter())
        await #expect(throws: StorageError.noSpace) {
            try await store.write(Data([1]), to: Self.path)
        }
        #expect(await !store.fileExists(Self.path))
    }

    @Test("Writing runs off the main thread, even when the caller is on the main actor (PDF §8)")
    @MainActor
    func offMainActor() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let writer = ThreadRecordingWriter()
        let store = FileStore(root: folder.url, writer: writer)
        try await store.write(Data([1]), to: Self.path)
        #expect(writer.ranOnMainThread.withLock { $0 } == false)
    }
}
