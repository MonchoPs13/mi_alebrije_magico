import Foundation
import Testing

@testable import AlebrijeCore

@Suite("FileLayout")
struct FileLayoutTests {
    let id = UUID(uuidString: "6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F")!

    @Test("Paths follow PDF §7")
    func paths() {
        #expect(FileLayout.thumbnail(alebrije: id) == "Thumbnails/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.png")
        #expect(FileLayout.photo(id) == "Photos/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.jpg")
        #expect(FileLayout.photoThumbnail(id) == "Photos/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F_thumb.jpg")
        #expect(FileLayout.storeFileName == "MiAlebrije.store")
    }

    @Test("Paths read back to their owner")
    func owners() {
        #expect(FileLayout.owner(of: FileLayout.thumbnail(alebrije: id)) == .alebrijeThumbnail(id))
        #expect(FileLayout.owner(of: FileLayout.photo(id)) == .photo(id))
        #expect(FileLayout.owner(of: FileLayout.photoThumbnail(id)) == .photoThumbnail(id))
        #expect(FileLayout.owner(of: "Photos/\(id.uuidString.lowercased()).jpg") == .photo(id), "case doesn't matter")
    }

    @Test(
        "Paths that don't follow the layout have no owner",
        arguments: [
            "Thumbnails/not-a-uuid.png", "Photos/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.png",
            "Thumbnails/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.jpg", "Other/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.png",
            "Photos/sub/6F1C2B8E-3D4A-4B5C-9E7F-0A1B2C3D4E5F.jpg", "MiAlebrije.store", "",
        ]
    )
    func noOwner(path: String) {
        #expect(FileLayout.owner(of: path) == nil)
    }
}

@Suite("OrphanFinder")
struct OrphanFinderTests {
    let alebrije = UUID()
    let deletedAlebrije = UUID()
    let photo = UUID()
    let deletedPhoto = UUID()

    @Test("Files whose row is gone are orphans; files with rows are kept")
    func findsOrphans() {
        let onDisk = [
            FileLayout.thumbnail(alebrije: alebrije),
            FileLayout.thumbnail(alebrije: deletedAlebrije),
            FileLayout.photo(photo),
            FileLayout.photoThumbnail(photo),
            FileLayout.photo(deletedPhoto),
            FileLayout.photoThumbnail(deletedPhoto),
        ]
        let orphans = OrphanFinder.orphans(onDisk: onDisk, alebrijeIDs: [alebrije], photoIDs: [photo])
        #expect(
            orphans
                == [
                    FileLayout.photo(deletedPhoto), FileLayout.photoThumbnail(deletedPhoto),
                    FileLayout.thumbnail(alebrije: deletedAlebrije),
                ].sorted()
        )
    }

    @Test("Unknown files inside the app's folders are orphans")
    func unknownInManagedFolders() {
        let orphans = OrphanFinder.orphans(
            onDisk: ["Photos/.tmp-123", "Thumbnails/old.png"], alebrijeIDs: [], photoIDs: [])
        #expect(orphans == ["Photos/.tmp-123", "Thumbnails/old.png"])
    }

    @Test("The store and anything outside the app's folders are never reported")
    func neverTouchesStore() {
        let onDisk = [
            "MiAlebrije.store", "MiAlebrije.store-wal", "MiAlebrije.store-shm", "default.store", ".DS_Store",
            "Other/file.png",
        ]
        #expect(OrphanFinder.orphans(onDisk: onDisk, alebrijeIDs: [], photoIDs: []).isEmpty)
    }

    @Test("A photo ID doesn't keep an alebrije thumbnail alive, and the other way round")
    func idsDontCross() {
        let shared = UUID()
        let onDisk = [FileLayout.thumbnail(alebrije: shared), FileLayout.photo(shared)]
        #expect(
            OrphanFinder.orphans(onDisk: onDisk, alebrijeIDs: [], photoIDs: [shared]) == [
                FileLayout.thumbnail(alebrije: shared)
            ])
        #expect(OrphanFinder.orphans(onDisk: onDisk, alebrijeIDs: [shared], photoIDs: []) == [FileLayout.photo(shared)])
    }
}
