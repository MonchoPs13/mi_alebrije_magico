import Foundation
import Testing

@testable import AlebrijeCore

@Suite("Navigation flows (PDF §4)")
struct NavigationFlowTests {
    let id = UUID()

    @Test("Create: gallery → 4 → 5 → 6 → Terminar → gallery")
    func createFlow() {
        var nav = NavigationModel()
        nav.openWorkshop()
        nav.next()
        nav.next()
        #expect(nav.path == [.builder, .decorator, .ofrenda])
        nav.next()
        #expect(nav.path == [.builder, .decorator, .ofrenda], "Siguiente does nothing on Screen 6")
        nav.finishWorkshop()
        #expect(nav.path.isEmpty)
    }

    @Test("← Anterior steps back through the workshop")
    func anterior() {
        var nav = NavigationModel(path: [.builder, .decorator, .ofrenda])
        nav.back()
        #expect(nav.top == .decorator)
        nav.back()
        #expect(nav.top == .builder)
    }

    @Test("Editar opens Screen 4 on top of the gallery")
    func edit() {
        var nav = NavigationModel()
        nav.openWorkshop()
        #expect(nav.path == [.builder])
    }

    @Test("¡A Jugar! from Screen 6: Atrás returns to Screen 6, then Terminar to the gallery")
    func playFromOfrenda() {
        var nav = NavigationModel(path: [.builder, .decorator, .ofrenda])
        let opened = nav.play(.alebrije(id))
        #expect(opened)
        #expect(nav.top == .play(.alebrije(id), source: .ofrenda))
        nav.back()
        #expect(nav.top == .ofrenda)
        nav.finishWorkshop()
        #expect(nav.path.isEmpty)
    }

    @Test("¡A Jugar! from the gallery: Atrás returns to the gallery")
    func playFromGallery() {
        var nav = NavigationModel()
        nav.play(.alebrije(id))
        #expect(nav.path == [.play(.alebrije(id), source: .gallery)])
        nav.back()
        #expect(nav.path.isEmpty)
    }

    @Test("¡A Jugar! from Mis fotos: Atrás returns to Mis fotos")
    func playFromPhotos() {
        var nav = NavigationModel()
        nav.openPhotos()
        nav.play(.alebrije(id))
        #expect(nav.top == .play(.alebrije(id), source: .photos))
        nav.back()
        #expect(nav.path == [.photos])
    }

    @Test("A guest plays the unsaved draft from Screen 6")
    func guestPlaysDraft() {
        var nav = NavigationModel(path: [.builder, .decorator, .ofrenda])
        nav.play(.draft)
        #expect(nav.top == .play(.draft, source: .ofrenda))
    }

    @Test(
        "¡A Jugar! can't be opened from Screens 4, 5 or from itself",
        arguments: [[Route.builder], [.builder, .decorator], [.play(.draft, source: .gallery)]]
    )
    func playNotAllowed(path: [Route]) {
        var nav = NavigationModel(path: path)
        let opened = nav.play(.alebrije(id))
        #expect(!opened)
        #expect(nav.path == path)
    }

    @Test(
        "🏠 Galería always lands on the gallery",
        arguments: [
            [Route.builder], [.builder, .decorator, .ofrenda], [.photos],
            [.photos, .play(.alebrije(UUID()), source: .photos)],
            [.builder, .decorator, .ofrenda, .play(.draft, source: .ofrenda)],
        ]
    )
    func galleryButton(path: [Route]) {
        var nav = NavigationModel(path: path)
        nav.goToGallery()
        #expect(nav.path.isEmpty)
        #expect(nav.top == nil)
    }

    @Test("Back at the gallery does nothing")
    func backAtRoot() {
        var nav = NavigationModel()
        nav.back()
        #expect(nav.path.isEmpty)
    }

    @Test("\"+ Crear Alebrije\" from the Mis fotos sheet starts the workshop over the gallery")
    func createFromPhotosSheet() {
        var nav = NavigationModel(path: [.photos])
        nav.openWorkshop()
        #expect(nav.path == [.builder])
    }

    @Test("The model survives a JSON round trip (state restoration)")
    func codable() throws {
        let nav = NavigationModel(path: [.photos, .play(.alebrije(id), source: .photos)])
        let data = try JSONEncoder().encode(nav)
        #expect(try JSONDecoder().decode(NavigationModel.self, from: data) == nav)
    }
}

@Suite("Navigation decisions")
struct NavigationDecisionTests {
    @Test(
        "🏠 Galería asks first only in the workshop with unsaved changes",
        arguments: [
            ([Route](), true, GalleryRequest.go),
            ([.builder], false, .go),
            ([.builder], true, .confirmDiscard),
            ([.builder, .decorator], true, .confirmDiscard),
            ([.builder, .decorator, .ofrenda], true, .confirmDiscard),
            ([.builder, .decorator, .ofrenda, .play(.draft, source: .ofrenda)], true, .go),
            ([.photos], true, .go),
        ]
    )
    func galleryRequest(path: [Route], unsaved: Bool, expected: GalleryRequest) {
        #expect(NavigationModel(path: path).galleryRequest(hasUnsavedChanges: unsaved) == expected)
    }

    @Test("Loading goes to profile creation with no profiles, otherwise to ¿Quién juega?")
    func launch() {
        #expect(NavigationModel.launchDestination(profileCount: 0) == .createProfile)
        #expect(NavigationModel.launchDestination(profileCount: 1) == .pickProfile)
        #expect(NavigationModel.launchDestination(profileCount: 6) == .pickProfile)
    }

    @Test("At most 6 profiles")
    func profileLimit() {
        #expect(ProfileRules.canCreate(count: 0))
        #expect(ProfileRules.canCreate(count: 5))
        #expect(!ProfileRules.canCreate(count: 6))
        #expect(!ProfileRules.canCreate(count: 7))
    }

    @Test("Tomar nueva foto with 0, 1 and 2+ alebrijes, and as a guest")
    func takePhoto() {
        let one = UUID()
        #expect(TakePhotoDecision.decide(isGuest: false, alebrijeIDs: []) == .createFirst)
        #expect(TakePhotoDecision.decide(isGuest: false, alebrijeIDs: [one]) == .play(one))
        #expect(TakePhotoDecision.decide(isGuest: false, alebrijeIDs: [one, UUID()]) == .pickAlebrije)
        #expect(TakePhotoDecision.decide(isGuest: true, alebrijeIDs: []) == .needsProfile)
    }
}
