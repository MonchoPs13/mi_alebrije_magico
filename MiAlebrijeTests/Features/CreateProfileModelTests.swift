import AlebrijeCore
import Foundation
import Testing

@testable import MiAlebrije

@Suite("Screen 2: ¡Crea tu perfil!")
@MainActor
struct CreateProfileModelTests {
    private static let avatars = ["avatar_calaverita", "avatar_cempasuchil", "avatar_xolo"]

    @Test("One avatar is preselected")
    func preselected() {
        let model = CreateProfileModel(avatarIDs: Self.avatars, pick: { $0.last })
        #expect(model.selectedAvatarID == "avatar_xolo")
        #expect(CreateProfileModel(avatarIDs: Self.avatars).selectedAvatarID.hasPrefix("avatar_"))
    }

    @Test("An empty name shakes the field and asks for a name")
    func emptyName() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let model = CreateProfileModel(avatarIDs: Self.avatars)
        model.name = "   "
        #expect(model.create(in: fixture.library) == nil)
        #expect(model.emptyAttempts == 1)
        #expect(model.messageKey == "name.error.empty")
        _ = model.create(in: fixture.library)
        #expect(model.emptyAttempts == 2)
    }

    @Test("A blocked word gets the gentle message, without a shake")
    func blocked() throws {
        let fixture = try LibraryFixture(blockedWords: "caca")
        defer { fixture.folder.delete() }
        let model = CreateProfileModel(avatarIDs: Self.avatars)
        model.name = "Caca"
        #expect(model.create(in: fixture.library) == nil)
        #expect(model.messageKey == "name.error.blocked")
        #expect(model.emptyAttempts == 0)
    }

    @Test("\"sofia\" is taken when \"Sofía\" exists")
    func taken() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        try fixture.library.createProfile(name: "Sofía", avatarID: "avatar_xolo")
        let model = CreateProfileModel(avatarIDs: Self.avatars)
        model.name = "sofia"
        #expect(model.create(in: fixture.library) == nil)
        #expect(model.messageKey == "name.error.taken")
    }

    @Test("Typing stops at 12 characters")
    func limit() {
        let model = CreateProfileModel(avatarIDs: Self.avatars)
        model.name = "Maximilianoss"
        #expect(model.name == "Maximilianos")
        #expect(model.name.count == NameValidator.Limits.profile)
    }

    @Test("A good name saves the profile with the chosen avatar and clears the message")
    func success() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let model = CreateProfileModel(avatarIDs: Self.avatars, pick: { $0.first })
        model.name = ""
        _ = model.create(in: fixture.library)
        model.name = "Luna"
        model.selectedAvatarID = "avatar_cempasuchil"
        let profile = try #require(model.create(in: fixture.library))
        #expect(profile.name == "Luna")
        #expect(profile.avatarID == "avatar_cempasuchil")
        #expect(model.messageKey == nil)
        #expect(try fixture.library.profileCount() == 1)

        let session = AppSession()
        session.signIn(profile, library: fixture.library)
        #expect(session.profileID == profile.id)
    }
}
