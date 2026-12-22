import AlebrijeCore
import Foundation
import SwiftData
import Testing

@testable import MiAlebrije

@Suite("Library: saving and deleting")
@MainActor
struct LibrarySaveTests {
    static let png = Data([0x89, 0x50, 0x4E, 0x47])
    static let design = AlebrijeConfig(
        headID: "head_xolo", bodyID: "body_ave", wingsID: nil, tailID: "tail_dragon")

    private func profile(in fixture: LibraryFixture) throws -> Profile {
        try fixture.library.createProfile(name: "Citlali", avatarID: "avatar_xolo")
    }

    @Test("Saving twice with the same id updates one alebrije instead of making a copy (PDF §5 Screen 6)")
    func saveAndUpdate() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let owner = try profile(in: fixture)
        let id = UUID()
        let first = try await fixture.library.saveAlebrije(
            id: id, config: Self.design, name: "Chispa", thumbnailPNG: Self.png, owner: owner,
            now: .init(timeIntervalSince1970: 0))
        #expect(await fixture.library.files.imageFiles() == [FileLayout.thumbnail(alebrije: id)])

        var changed = Self.design
        changed.wingsID = "wings_monarca"
        let second = try await fixture.library.saveAlebrije(
            id: id, config: changed, name: "Cometa", thumbnailPNG: Data([1]), owner: owner,
            now: .init(timeIntervalSince1970: 50))
        #expect(first === second)
        #expect(try fixture.count(Alebrije.self) == 1)
        #expect(second.name == "Cometa")
        #expect(second.config == changed)
        #expect(second.updatedAt == .init(timeIntervalSince1970: 50))
        #expect(second.createdAt == .init(timeIntervalSince1970: 0))
        #expect(try Data(contentsOf: fixture.library.files.url(for: second.thumbnailPath)) == Data([1]))
    }

    @Test("A full disk gives noSpace and saves nothing")
    func fullDisk() async throws {
        let folder = try TemporaryFolder()
        defer { folder.delete() }
        let library = Library(
            container: try PersistenceController.inMemory(),
            files: FileStore(root: folder.url, writer: FullDiskWriter()),
            validator: NameValidator(blockedWords: []))
        let owner = try library.createProfile(name: "Luna", avatarID: "avatar_xolo")
        await #expect(throws: StorageError.noSpace) {
            _ = try await library.saveAlebrije(
                id: UUID(), config: Self.design, name: "Chispa", thumbnailPNG: Self.png, owner: owner)
        }
        await #expect(throws: StorageError.noSpace) {
            _ = try await library.savePhoto(
                jpeg: Self.png, thumbnailJPEG: Self.png, alebrijeName: "Chispa", sceneID: "scene_ofrenda",
                owner: owner)
        }
        #expect(try library.context.fetchCount(FetchDescriptor<Alebrije>()) == 0)
        #expect(try library.context.fetchCount(FetchDescriptor<Photo>()) == 0)
        #expect(await library.files.imageFiles().isEmpty)

        let error = await #expect(throws: Library.ProfileError.self) {
            _ = try await library.createProfileAndSave(
                name: "Tizoc", avatarID: "avatar_xolo", alebrijeID: UUID(), config: Self.design,
                alebrijeName: "Chispa", thumbnailPNG: Self.png)
        }
        #expect(error == .storage(.noSpace))
        #expect(try library.context.fetch(FetchDescriptor<Profile>()).map(\.name) == ["Luna"], "no guest profile kept")
    }

    @Test("A guest's first save creates the profile and the alebrije together (PDF §7)")
    func createProfileAndSave() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let saved = try await fixture.library.createProfileAndSave(
            name: "Tizoc", avatarID: "avatar_calaverita", alebrijeID: UUID(), config: Self.design,
            alebrijeName: "Canela", thumbnailPNG: Self.png)
        #expect(saved.alebrije.owner === saved.profile)
        #expect(try fixture.count(Profile.self) == 1)
        #expect(try fixture.count(Alebrije.self) == 1)
        await #expect(throws: Library.ProfileError.name(.alreadyTaken)) {
            _ = try await fixture.library.createProfileAndSave(
                name: "tizoc", avatarID: "avatar_xolo", alebrijeID: UUID(), config: Self.design,
                alebrijeName: "Otro", thumbnailPNG: Self.png)
        }
    }

    @Test("Photos are saved with both images and survive their alebrije's deletion (PDF §5 Screen 8)")
    func photos() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let owner = try profile(in: fixture)
        let alebrije = try await fixture.library.saveAlebrije(
            id: UUID(), config: Self.design, name: "Chispa", thumbnailPNG: Self.png, owner: owner)
        let photo = try await fixture.library.savePhoto(
            jpeg: Data([1]), thumbnailJPEG: Data([2]), alebrijeName: alebrije.name, sceneID: "scene_panteon",
            owner: owner)
        #expect(await fixture.library.files.imageFiles().count == 3)

        try await fixture.library.delete(alebrije)
        #expect(try fixture.count(Alebrije.self) == 0)
        #expect(try fixture.context.fetch(FetchDescriptor<Photo>()).map(\.alebrijeName) == ["Chispa"])
        #expect(await fixture.library.files.imageFiles() == [photo.imagePath, photo.thumbnailPath].sorted())

        try await fixture.library.delete(photo)
        #expect(try fixture.count(Photo.self) == 0)
        #expect(await fixture.library.files.imageFiles().isEmpty)
    }

    @Test("Borrar todo removes every row and image, and keeps the store")
    func deleteEverything() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let owner = try profile(in: fixture)
        try await fixture.library.saveAlebrije(
            id: UUID(), config: Self.design, name: "Chispa", thumbnailPNG: Self.png, owner: owner)
        try await fixture.library.savePhoto(
            jpeg: Data([1]), thumbnailJPEG: Data([2]), alebrijeName: "Chispa", sceneID: "scene_ofrenda", owner: owner)
        let store = fixture.folder.url.appending(path: FileLayout.storeFileName)
        try Data([1]).write(to: store)

        try await fixture.library.deleteEverything()
        #expect(try fixture.count(Profile.self) == 0)
        #expect(try fixture.count(Alebrije.self) == 0)
        #expect(try fixture.count(Photo.self) == 0)
        #expect(await fixture.library.files.imageFiles().isEmpty)
        #expect(FileManager.default.fileExists(atPath: store.path(percentEncoded: false)))
    }

    @Test("Launch cleanup deletes only files no row owns, never the store")
    func cleanUp() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let owner = try profile(in: fixture)
        let kept = try await fixture.library.saveAlebrije(
            id: UUID(), config: Self.design, name: "Chispa", thumbnailPNG: Self.png, owner: owner)
        let files = fixture.library.files
        let orphanThumbnail = FileLayout.thumbnail(alebrije: UUID())
        let orphanPhoto = FileLayout.photo(UUID())
        try await files.write(Self.png, to: orphanThumbnail)
        try await files.write(Self.png, to: orphanPhoto)
        let store = fixture.folder.url.appending(path: FileLayout.storeFileName)
        try Data([1]).write(to: store)

        #expect(await fixture.library.cleanUpOrphans() == 2)
        #expect(await files.imageFiles() == [kept.thumbnailPath])
        #expect(FileManager.default.fileExists(atPath: store.path(percentEncoded: false)))
    }
}
