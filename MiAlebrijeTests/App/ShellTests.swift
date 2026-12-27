import AlebrijeCore
import Foundation
import SwiftData
import Testing

@testable import MiAlebrije

@Suite("App session")
@MainActor
struct AppSessionTests {
    @Test("Nobody plays at first; signing in picks the profile and moves it to the front")
    func signIn() throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let start = Date(timeIntervalSince1970: 1_000_000)
        let older = try fixture.library.createProfile(name: "Mateo", avatarID: "avatar_xolo", now: start)
        try fixture.library.createProfile(name: "Sofía", avatarID: "avatar_xolo", now: start.addingTimeInterval(60))

        let session = AppSession()
        #expect(session.player == nil)
        #expect(!session.isGuest)
        session.signIn(older, library: fixture.library, now: start.addingTimeInterval(120))
        #expect(session.player == .profile(older.id))
        #expect(session.profileID == older.id)
        let order = try fixture.context.fetch(Queries.profiles).map(\.name)
        #expect(order == ["Mateo", "Sofía"])
    }

    @Test("A guest has no profile; Salir clears who plays and the pulse")
    func guestAndSignOut() {
        let session = AppSession()
        session.enterGuest()
        #expect(session.isGuest)
        #expect(session.profileID == nil)
        session.lastSavedAlebrijeID = UUID()
        session.signOut()
        #expect(session.player == nil)
        #expect(session.lastSavedAlebrijeID == nil)
    }
}

@Suite("Router")
@MainActor
struct RouterTests {
    @Test("Intents follow the core's rules; a back swipe only steps back")
    func intents() {
        let router = Router()
        router.openWorkshop()
        #expect(router.path == [.builder])
        router.goToGallery()
        #expect(router.path.isEmpty)

        let id = UUID()
        #expect(router.play(.alebrije(id)))
        #expect(router.path == [.play(.alebrije(id), source: .gallery)])
        router.path = []  // the system's back swipe
        #expect(router.path.isEmpty)

        router.openPhotos()
        router.path = [.photos, .builder]  // the stack never pushes through the binding
        #expect(router.path == [.photos])
    }

    @Test("Sheets open and reset closes them with the path")
    func sheets() {
        let router = Router()
        router.present(.parental)
        #expect(router.sheet == .parental)
        router.openWorkshop()
        router.reset()
        #expect(router.sheet == nil)
        #expect(router.path.isEmpty)

        router.present(.createProfile)
        router.dismissSheet()
        #expect(router.sheet == nil)
    }

    @Test("Editar opens the workshop on that alebrije; a new one or a reset forgets it")
    func edit() {
        let router = Router()
        let id = UUID()
        router.edit(id)
        #expect(router.path == [.builder])
        #expect(router.editingAlebrijeID == id)
        router.goToGallery()
        router.openWorkshop()
        #expect(router.editingAlebrijeID == nil)
        router.edit(id)
        router.reset()
        #expect(router.editingAlebrijeID == nil)
    }
}

@Suite("Test scenarios")
@MainActor
struct ScenarioTests {
    @Test(
        "Each scenario seeds its profiles and alebrijes, with a thumbnail file each", arguments: TestScenario.allCases)
    func counts(scenario: TestScenario) async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        try await scenario.seed(fixture.library, catalog: CatalogLoader.app)

        let profiles = try fixture.context.fetch(Queries.profiles)
        #expect(profiles.count == scenario.profileCount)
        #expect(profiles.map(\.name) == Array(TestScenario.profileNames.prefix(scenario.profileCount)))
        let alebrijes = try profiles.first.map { try fixture.context.fetch(Queries.alebrijes(of: $0.id)) } ?? []
        #expect(alebrijes.count == scenario.alebrijeCount)
        if scenario == .gallery {
            #expect(alebrijes.map(\.name) == TestScenario.alebrijeNames, "Newest first")
        }
        for alebrije in alebrijes.prefix(5) {
            let file = fixture.folder.url.appending(path: alebrije.thumbnailPath)
            #expect(FileManager.default.fileExists(atPath: file.path))
        }
    }
}
