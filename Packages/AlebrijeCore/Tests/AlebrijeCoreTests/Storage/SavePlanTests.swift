import Foundation
import Testing

@testable import AlebrijeCore

/// A disk in memory whose writes and deletes can fail at chosen paths. Each test uses it from one task at a time.
private final class FakeDisk: FileSteps, @unchecked Sendable {
    var files: [String: Data] = [:]
    var failingWrites: Set<String> = []
    var failingRemoves: Set<String> = []

    func fileExists(_ path: String) -> Bool { files[path] != nil }

    func write(_ data: Data, to path: String) throws(StorageError) {
        if failingWrites.contains(path) { throw .noSpace }
        files[path] = data
    }

    func remove(_ path: String) throws(StorageError) {
        if failingRemoves.contains(path) { throw .writeFailed }
        files[path] = nil
    }
}

/// A database of row names whose save can fail. Staged changes only count once saved.
private final class FakeRows: RowSteps {
    var saved: Set<String> = []
    var staged: Set<String>?
    var failsToSave = false

    func insert(_ rows: String...) { staged = (staged ?? saved).union(rows) }
    func delete(_ rows: String...) { staged = (staged ?? saved).subtracting(rows) }

    func save() throws(StorageError) {
        if failsToSave { throw .writeFailed }
        saved = staged ?? saved
        staged = nil
    }

    func discardChanges() { staged = nil }
}

@Suite("SavePlan: saving an alebrije")
struct SaveAlebrijeTests {
    static let path = FileLayout.thumbnail(alebrije: UUID())
    static let new = Data([1])
    static let old = Data([0])

    @Test("Success: the thumbnail and the row are both saved")
    func success() async throws {
        let disk = FakeDisk()
        let rows = FakeRows()
        try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
            rows.insert("a")
        }
        #expect(disk.files == [Self.path: Self.new])
        #expect(rows.saved == ["a"])
    }

    @Test("The thumbnail write fails: nothing is saved and no row is staged")
    func writeFails() async {
        let disk = FakeDisk()
        disk.failingWrites = [Self.path]
        let rows = FakeRows()
        await #expect(throws: StorageError.noSpace) {
            try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
                rows.insert("a")
            }
        }
        #expect(disk.files.isEmpty)
        #expect(rows.saved.isEmpty && rows.staged == nil)
    }

    @Test("The row fails on a new alebrije: its thumbnail is deleted again")
    func rowFailsOnNew() async {
        let disk = FakeDisk()
        let rows = FakeRows()
        rows.failsToSave = true
        await #expect(throws: StorageError.writeFailed) {
            try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
                rows.insert("a")
            }
        }
        #expect(disk.files.isEmpty)
        #expect(rows.saved.isEmpty && rows.staged == nil)
    }

    @Test("Updating: a failed write keeps the old thumbnail and row")
    func updateWriteFails() async {
        let disk = FakeDisk()
        disk.files = [Self.path: Self.old]
        disk.failingWrites = [Self.path]
        let rows = FakeRows()
        rows.saved = ["a"]
        await #expect(throws: StorageError.self) {
            try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
                rows.insert("a")
            }
        }
        #expect(disk.files == [Self.path: Self.old])
        #expect(rows.saved == ["a"])
    }

    @Test("Updating: if the row fails, the file stays (the accepted exception: newer picture, older design)")
    func updateRowFails() async {
        let disk = FakeDisk()
        disk.files = [Self.path: Self.old]
        let rows = FakeRows()
        rows.saved = ["a"]
        rows.failsToSave = true
        await #expect(throws: StorageError.self) {
            try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
                rows.insert("a")
            }
        }
        #expect(disk.files == [Self.path: Self.new], "the row still owns a file, so none is orphaned or missing")
        #expect(rows.saved == ["a"] && rows.staged == nil)
    }

    @Test("Guest saves: creating the profile and the alebrije in one step keeps neither when the row fails")
    func createProfileAndSave() async {
        let disk = FakeDisk()
        let rows = FakeRows()
        rows.failsToSave = true
        await #expect(throws: StorageError.self) {
            try await SavePlan.saveAlebrije(thumbnail: Self.new, at: Self.path, files: disk, rows: rows) {
                rows.insert("profile", "a")
            }
        }
        #expect(rows.saved.isEmpty && disk.files.isEmpty)
    }
}

@Suite("SavePlan: saving a photo")
struct SavePhotoTests {
    enum Step: CaseIterable { case image, thumbnail, row }

    static let id = UUID()
    static let image = FileLayout.photo(id)
    static let thumbnail = FileLayout.photoThumbnail(id)

    private func save(disk: FakeDisk, rows: FakeRows) async throws(StorageError) {
        try await SavePlan.savePhoto(
            image: Data([1]), at: Self.image, thumbnail: Data([2]), at: Self.thumbnail, files: disk, rows: rows
        ) { rows.insert("photo") }
    }

    @Test("Success: both images and the row")
    func success() async throws {
        let disk = FakeDisk()
        let rows = FakeRows()
        try await save(disk: disk, rows: rows)
        #expect(Set(disk.files.keys) == [Self.image, Self.thumbnail])
        #expect(rows.saved == ["photo"])
    }

    @Test("A failure at any step leaves no file and no row", arguments: Step.allCases)
    func failure(at step: Step) async {
        let disk = FakeDisk()
        let rows = FakeRows()
        switch step {
        case .image: disk.failingWrites = [Self.image]
        case .thumbnail: disk.failingWrites = [Self.thumbnail]
        case .row: rows.failsToSave = true
        }
        await #expect(throws: StorageError.self) { try await save(disk: disk, rows: rows) }
        #expect(disk.files.isEmpty, "left behind: \(disk.files.keys.sorted())")
        #expect(rows.saved.isEmpty && rows.staged == nil)
    }
}

@Suite("SavePlan: deleting")
struct DeleteTests {
    static let paths = [FileLayout.thumbnail(alebrije: UUID()), FileLayout.photo(UUID())]

    private func setUp() -> (FakeDisk, FakeRows) {
        let disk = FakeDisk()
        for path in Self.paths { disk.files[path] = Data([1]) }
        let rows = FakeRows()
        rows.saved = ["profile", "a", "photo"]
        return (disk, rows)
    }

    @Test("Success: the rows go first, then the files")
    func success() async throws {
        let (disk, rows) = setUp()
        let left = try await SavePlan.delete(files: Self.paths, from: disk, rows: rows) {
            rows.delete("profile", "a", "photo")
        }
        #expect(rows.saved.isEmpty)
        #expect(disk.files.isEmpty)
        #expect(left.isEmpty)
    }

    @Test("The rows can't be saved: nothing changes, files included")
    func rowFails() async {
        let (disk, rows) = setUp()
        rows.failsToSave = true
        await #expect(throws: StorageError.self) {
            try await SavePlan.delete(files: Self.paths, from: disk, rows: rows) { rows.delete("a") }
        }
        #expect(rows.saved == ["profile", "a", "photo"] && rows.staged == nil)
        #expect(Set(disk.files.keys) == Set(Self.paths))
    }

    @Test("A file that can't be removed is left for cleanup; the delete still happened")
    func fileFails() async throws {
        let (disk, rows) = setUp()
        disk.failingRemoves = [Self.paths[1]]
        let left = try await SavePlan.delete(files: Self.paths, from: disk, rows: rows) { rows.delete("a", "photo") }
        #expect(rows.saved == ["profile"])
        #expect(left == [Self.paths[1]])
        #expect(Set(disk.files.keys) == [Self.paths[1]])
        // The leftover has no row, so the next launch's cleanup removes it.
        #expect(OrphanFinder.orphans(onDisk: left, alebrijeIDs: [], photoIDs: []) == left)
    }
}

@Suite("StorageError")
struct StorageErrorTests {
    @Test("A full disk reads as noSpace, however the system reports it")
    func fullDisk() {
        let posix = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        let cocoa = NSError(domain: NSCocoaErrorDomain, code: 640)
        let wrapped = NSError(domain: NSCocoaErrorDomain, code: 512, userInfo: [NSUnderlyingErrorKey: posix])
        #expect(StorageError.from(posix) == .noSpace)
        #expect(StorageError.from(cocoa) == .noSpace)
        #expect(StorageError.from(wrapped) == .noSpace)
        #expect(StorageError.from(POSIXError(.ENOSPC)) == .noSpace)
        #expect(StorageError.from(CocoaError(.fileWriteOutOfSpace)) == .noSpace)
    }

    @Test("Other errors read as writeFailed; storage errors stay as they are")
    func others() {
        #expect(StorageError.from(NSError(domain: NSPOSIXErrorDomain, code: Int(EACCES))) == .writeFailed)
        #expect(StorageError.from(CocoaError(.fileWriteNoPermission)) == .writeFailed)
        #expect(StorageError.from(StorageError.notFound) == .notFound)
    }

    @Test("Each error has its own message key")
    func messageKeys() {
        let keys = [StorageError.noSpace, .writeFailed, .notFound].map(\.messageKey)
        #expect(keys == ["storage.noSpace", "storage.writeFailed", "storage.notFound"])
    }
}
