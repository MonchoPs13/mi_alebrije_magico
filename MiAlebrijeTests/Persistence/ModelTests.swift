import AlebrijeCore
import Foundation
import SwiftData
import Testing

@testable import MiAlebrije

@Suite("Saved data models")
@MainActor
struct ModelTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try PersistenceController.inMemory()
    }

    private func makeAlebrije(_ name: String, owner: Profile) throws -> Alebrije {
        let config = Alebrije.defaultConfig(catalog: try CatalogLoader.load())
        let alebrije = Alebrije(name: name, configData: try ConfigCodec.encode(config), owner: owner)
        context.insert(alebrije)
        return alebrije
    }

    @Test("Deleting a profile deletes its alebrijes and photos")
    func cascade() throws {
        let profile = Profile(name: "Sofía", avatarID: "avatar_xolo")
        context.insert(profile)
        _ = try makeAlebrije("Chispa", owner: profile)
        context.insert(Photo(alebrijeName: "Chispa", sceneID: "scene_ofrenda", owner: profile))
        try context.save()

        context.delete(profile)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<Profile>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Alebrije>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Photo>()) == 0)
    }

    @Test("A photo keeps its alebrije's name after the alebrije is deleted (PDF §5 Screen 8)")
    func photoSurvives() throws {
        let profile = Profile(name: "Tizoc", avatarID: "avatar_calaverita")
        context.insert(profile)
        let alebrije = try makeAlebrije("Canela", owner: profile)
        context.insert(Photo(alebrijeName: alebrije.name, sceneID: "scene_panteon", owner: profile))
        try context.save()

        context.delete(alebrije)
        try context.save()
        let photos = try context.fetch(FetchDescriptor<Photo>())
        #expect(photos.map(\.alebrijeName) == ["Canela"])
    }

    @Test("An unreadable design gives the default alebrije instead of crashing (PDF §7)")
    func unreadableConfig() throws {
        let profile = Profile(name: "Luna", avatarID: "avatar_xolo")
        context.insert(profile)
        let alebrije = Alebrije(name: "Roto", configData: Data("not json".utf8), owner: profile)
        context.insert(alebrije)
        #expect(alebrije.config == Alebrije.defaultConfig(catalog: try CatalogLoader.load()))
    }

    @Test("Paths and the folded name come from the core rules")
    func derivedFields() throws {
        let profile = Profile(name: "Sofía", avatarID: "avatar_xolo")
        #expect(profile.nameKey == NameValidator.fold("sofia"))
        let alebrije = Alebrije(name: "Chispa", configData: Data(), owner: profile)
        #expect(alebrije.thumbnailPath == FileLayout.thumbnail(alebrije: alebrije.id))
        let photo = Photo(alebrijeName: "Chispa", sceneID: "scene_ofrenda", owner: profile)
        #expect(photo.imagePath == FileLayout.photo(photo.id))
        #expect(photo.thumbnailPath == FileLayout.photoThumbnail(photo.id))
    }

    @Test("The shared queries filter by profile and sort newest first")
    func queries() throws {
        let sofia = Profile(name: "Sofía", avatarID: "avatar_xolo", now: Date(timeIntervalSince1970: 0))
        let tizoc = Profile(name: "Tizoc", avatarID: "avatar_xolo", now: Date(timeIntervalSince1970: 10))
        context.insert(sofia)
        context.insert(tizoc)
        let first = try makeAlebrije("Uno", owner: sofia)
        let second = try makeAlebrije("Dos", owner: sofia)
        first.updatedAt = Date(timeIntervalSince1970: 100)
        second.updatedAt = Date(timeIntervalSince1970: 200)
        _ = try makeAlebrije("Otro", owner: tizoc)
        try context.save()

        #expect(try context.fetch(Queries.profiles).map(\.name) == ["Tizoc", "Sofía"])
        #expect(try context.fetch(Queries.alebrijes(of: sofia.id)).map(\.name) == ["Dos", "Uno"])
        #expect(try context.fetch(Queries.profile(nameKey: NameValidator.fold("SOFIA"))).map(\.name) == ["Sofía"])
    }

    @Test("A profile saved in one launch is there in the next (store on disk, opened twice)")
    func relaunch() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "relaunch-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: FileLayout.storeFileName)

        do {
            let first = try PersistenceController.makeContainer(at: url)
            first.mainContext.insert(Profile(name: "Xóchitl", avatarID: "avatar_cempasuchil"))
            try first.mainContext.save()
        }
        let second = try PersistenceController.makeContainer(at: url)
        #expect(try second.mainContext.fetch(FetchDescriptor<Profile>()).map(\.name) == ["Xóchitl"])
    }
}
