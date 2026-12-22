import AlebrijeCore
import Foundation
import SwiftData
import Testing

@testable import MiAlebrije

/// A library on an in-memory database and a temporary folder.
@MainActor
struct LibraryFixture {
    let library: Library
    let folder: TemporaryFolder

    init(blockedWords: String = "caca") throws {
        folder = try TemporaryFolder()
        library = Library(
            container: try PersistenceController.inMemory(),
            files: FileStore(root: folder.url),
            validator: NameValidator(blockedWords: BlockedWords.parse(blockedWords)))
    }

    var context: ModelContext { library.context }

    func count<Model: PersistentModel>(_ type: Model.Type) throws -> Int {
        try context.fetchCount(FetchDescriptor<Model>())
    }
}

@Suite("Library: profiles")
@MainActor
struct LibraryProfileTests {
    @Test("A profile is created with a cleaned name and its folded key")
    func create() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let profile = try fixture.library.createProfile(name: "  Sofía 🦄 ", avatarID: "avatar_xolo")
        #expect(profile.name == "Sofía")
        #expect(profile.nameKey == NameValidator.fold("Sofía"))
        #expect(try fixture.count(Profile.self) == 1)
    }

    @Test("\"sofia\" is refused when \"Sofía\" exists (case and accents ignored)")
    func duplicate() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        try fixture.library.createProfile(name: "Sofía", avatarID: "avatar_xolo")
        #expect(throws: Library.ProfileError.name(.alreadyTaken)) {
            _ = try fixture.library.createProfile(name: "sofia", avatarID: "avatar_xolo")
        }
        #expect(try fixture.count(Profile.self) == 1)
    }

    @Test("Empty and blocked names are refused with their messages")
    func badNames() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        #expect(throws: Library.ProfileError.name(.empty)) {
            _ = try fixture.library.createProfile(name: " 🦄 ", avatarID: "avatar_xolo")
        }
        #expect(throws: Library.ProfileError.name(.blocked)) {
            _ = try fixture.library.createProfile(name: "Caca", avatarID: "avatar_xolo")
        }
        #expect(Library.ProfileError.name(.blocked).messageKey == "name.error.blocked")
        #expect(try fixture.count(Profile.self) == 0)
    }

    @Test("A seventh profile is refused (PDF §5 Screen 2)")
    func limit() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        for name in ["Uno", "Dos", "Tres", "Cuatro", "Cinco", "Seis"] {
            _ = try fixture.library.createProfile(name: name, avatarID: "avatar_xolo")
        }
        #expect(throws: Library.ProfileError.limitReached) {
            _ = try fixture.library.createProfile(name: "Siete", avatarID: "avatar_xolo")
        }
        #expect(try fixture.count(Profile.self) == 6)
    }

    @Test("Picking a profile moves it to the top of \"¿Quién juega?\"")
    func markUsed() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let first = try fixture.library.createProfile(
            name: "Uno", avatarID: "avatar_xolo", now: .init(timeIntervalSince1970: 0))
        try fixture.library.createProfile(name: "Dos", avatarID: "avatar_xolo", now: .init(timeIntervalSince1970: 10))
        try fixture.library.markUsed(first, now: .init(timeIntervalSince1970: 20))
        #expect(try fixture.context.fetch(Queries.profiles).map(\.name) == ["Uno", "Dos"])
    }

    @Test("Deleting a profile removes its rows and its image files")
    func delete() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let profile = try fixture.library.createProfile(name: "Tizoc", avatarID: "avatar_xolo")
        let alebrije = Alebrije(name: "Chispa", configData: Data(), owner: profile)
        let photo = Photo(alebrijeName: "Chispa", sceneID: "scene_ofrenda", owner: profile)
        fixture.context.insert(alebrije)
        fixture.context.insert(photo)
        try fixture.context.save()
        let files = fixture.library.files
        for path in [alebrije.thumbnailPath, photo.imagePath, photo.thumbnailPath] {
            try await files.write(Data([1]), to: path)
        }

        try await fixture.library.delete(profile)
        #expect(try fixture.count(Profile.self) == 0)
        #expect(try fixture.count(Alebrije.self) == 0)
        #expect(try fixture.count(Photo.self) == 0)
        #expect(await files.imageFiles().isEmpty)
    }

    @Test("The app's blocked-words list loads")
    func bundledList() {
        let validator = Library.bundledValidator()
        #expect(validator.validate("Xóchitl", maxLength: NameValidator.Limits.profile) == .success("Xóchitl"))
    }
}
