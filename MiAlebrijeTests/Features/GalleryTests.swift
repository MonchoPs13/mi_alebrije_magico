import AlebrijeCore
import Foundation
import SwiftData
import Testing
import UIKit

@testable import MiAlebrije

/// Counts decodes, so tests can see what the cache reads.
@MainActor
private final class DecodeLog {
    var urls: [URL] = []
}

@Suite("Screen 3: thumbnail cache")
@MainActor
struct ThumbnailCacheTests {
    /// A real 4 × 4 PNG.
    private static var png: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).pngData { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
    }

    @Test("Loads a PNG once, then serves it from memory")
    func loadsOnce() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let files = FileStore(root: folder.url)
        let path = "Thumbnails/a.png"
        try FileManager.default.createDirectory(
            at: files.url(for: "Thumbnails"), withIntermediateDirectories: true)
        try Self.png.write(to: files.url(for: path))

        let log = DecodeLog()
        let cache = ThumbnailCache { url in
            await MainActor.run { log.urls.append(url) }
            return await ThumbnailCache.decodeFile(url)
        }
        #expect(cache.image(for: path) == nil)
        let image = await cache.load(path, from: files)
        #expect(image != nil)
        #expect(cache.image(for: path) != nil)
        await cache.load(path, from: files)
        #expect(log.urls.count == 1)
    }

    @Test("A missing file gives nil and isn't read again until it's removed")
    func missing() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let files = FileStore(root: folder.url)
        let log = DecodeLog()
        let cache = ThumbnailCache { url in
            await MainActor.run { log.urls.append(url) }
            return nil
        }
        #expect(await cache.load("Thumbnails/none.png", from: files) == nil)
        #expect(await cache.load("Thumbnails/none.png", from: files) == nil)
        #expect(log.urls.count == 1)
        cache.remove("Thumbnails/none.png")
        _ = await cache.load("Thumbnails/none.png", from: files)
        #expect(log.urls.count == 2)
    }

    @Test("Keeps at most `capacity` images, dropping the oldest, and empties on a memory warning")
    func capacityAndMemoryWarning() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let files = FileStore(root: folder.url)
        let png = Self.png
        let cache = ThumbnailCache { _ in UIImage(data: png) }
        let paths = (0...ThumbnailCache.capacity).map { "Thumbnails/\($0).png" }
        await cache.preload(paths, from: files)
        #expect(cache.count == ThumbnailCache.capacity)
        let last = try #require(paths.last)
        await cache.load(last, from: files)
        #expect(cache.image(for: last) != nil)
        #expect(cache.image(for: paths[0]) == nil, "The oldest went first")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(cache.count == 0)
    }
}

@Suite("Screen 3: what the gallery lists")
@MainActor
struct GalleryQueryTests {
    private static let design = AlebrijeConfig(
        headID: "head_xolo", bodyID: "body_ave", wingsID: nil, tailID: "tail_dragon")

    @Test("Only the active profile's alebrijes, the most recently saved first")
    func onlyMineNewestFirst() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let mine = try fixture.library.createProfile(name: "Mateo", avatarID: "avatar_xolo")
        let theirs = try fixture.library.createProfile(name: "Sofía", avatarID: "avatar_xolo")
        let png = Data([0x89, 0x50, 0x4E, 0x47])
        for (index, name) in ["Luzbel", "Pancho", "Coco"].enumerated() {
            _ = try await fixture.library.saveAlebrije(
                id: UUID(), config: Self.design, name: name, thumbnailPNG: png, owner: mine,
                now: Date(timeIntervalSince1970: Double(index) * 60))
        }
        _ = try await fixture.library.saveAlebrije(
            id: UUID(), config: Self.design, name: "Nube", thumbnailPNG: png, owner: theirs,
            now: Date(timeIntervalSince1970: 999))

        let listed = try fixture.context.fetch(Queries.alebrijes(of: mine.id)).map(\.name)
        #expect(listed == ["Coco", "Pancho", "Luzbel"])
        #expect(try fixture.context.fetch(Queries.alebrijes(of: UUID())).isEmpty, "A guest sees nothing")
    }
}

@Suite("Screen 3: selection")
struct GallerySelectionTests {
    @Test("A tap selects, the same tap clears, another tile moves the selection")
    func taps() {
        let first = UUID()
        let second = UUID()
        var selection = GallerySelection()
        #expect(!selection.isActive)
        selection.tap(first)
        #expect(selection.selectedID == first)
        selection.tap(second)
        #expect(selection.selectedID == second)
        selection.tap(second)
        #expect(!selection.isActive)
    }

    @Test("The X or empty space clears; a deleted alebrije clears too")
    func clearing() {
        let id = UUID()
        var selection = GallerySelection()
        selection.tap(id)
        selection.clear()
        #expect(!selection.isActive)

        selection.tap(id)
        selection.keep(onlyAmong: [id, UUID()])
        #expect(selection.selectedID == id)
        selection.keep(onlyAmong: [UUID()])
        #expect(!selection.isActive)
    }
}
