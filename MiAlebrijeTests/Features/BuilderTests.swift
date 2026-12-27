import AlebrijeCore
import Foundation
import Testing

@testable import MiAlebrije

@Suite("Workshop draft")
@MainActor
struct AlebrijeDraftTests {
    private let catalog = CatalogLoader.app
    private static let belly = RegionKey(part: .body, region: "belly")

    @Test("A new draft has the default part in every slot and nothing unsaved, but still needs saving")
    func newDraft() {
        let draft = AlebrijeDraft(newFrom: catalog)
        #expect(draft.config == .default(from: catalog))
        #expect(draft.alebrijeID == nil)
        #expect(!draft.hasUnsavedChanges)
        #expect(draft.needsSave)
        #expect(!draft.canUndo)
    }

    @Test("Edits go through the core's rules: undo for paint, a part swap clears it")
    func edits() throws {
        let draft = AlebrijeDraft(newFrom: catalog)
        try draft.apply(.fill(Self.belly, colorID: "color_turquesa"))
        #expect(draft.hasUnsavedChanges)
        #expect(draft.canUndo)
        draft.undo()
        #expect(!draft.hasUnsavedChanges)

        try draft.apply(.fill(Self.belly, colorID: "color_turquesa"))
        try draft.apply(.replacePart(.head, "head_xolo"))
        #expect(draft.config.headID == "head_xolo")
        #expect(draft.config.regions[Self.belly]?.colorID == "color_turquesa")
        #expect(!draft.canUndo)
    }

    @Test("Saving records the ID; later changes are unsaved again")
    func markSaved() throws {
        let draft = AlebrijeDraft(newFrom: catalog)
        let id = UUID()
        draft.markSaved(alebrijeID: id)
        #expect(draft.alebrijeID == id)
        #expect(!draft.needsSave)
        try draft.apply(.replacePart(.wings, nil))
        #expect(draft.hasUnsavedChanges)
    }

    @Test("Editing loads the saved design with nothing unsaved")
    func editing() {
        var saved = AlebrijeConfig.default(from: catalog)
        saved.headID = "head_xolo"
        saved.regions[Self.belly] = RegionStyle(colorID: "color_amarillo")
        let id = UUID()
        let draft = AlebrijeDraft(editing: id, config: saved, catalog: catalog)
        #expect(draft.config == saved)
        #expect(draft.alebrijeID == id)
        #expect(!draft.hasUnsavedChanges)
        #expect(!draft.needsSave)
    }

    @Test("A part the catalog no longer has becomes the default, without counting as a change")
    func repairs() {
        var saved = AlebrijeConfig.default(from: catalog)
        saved.headID = "head_gone"
        let draft = AlebrijeDraft(editing: UUID(), config: saved, catalog: catalog)
        #expect(draft.config.headID == catalog.defaultPartID(for: .head))
        #expect(!draft.hasUnsavedChanges)
    }
}

@Suite("Workshop draft lifetime")
@MainActor
struct DraftLifetimeTests {
    private let catalog = CatalogLoader.app

    @Test("+ Crear Alebrije and Editar each start a fresh draft, replacing any other")
    func start() {
        let session = AppSession()
        #expect(session.draft == nil)
        session.startNewDraft(catalog: catalog)
        let first = session.draft
        #expect(first?.alebrijeID == nil)

        let id = UUID()
        session.startEditing(id, config: .default(from: catalog), catalog: catalog)
        #expect(session.draft !== first)
        #expect(session.draft?.alebrijeID == id)
    }

    @Test("Sí, salir and Salir drop the draft")
    func discard() {
        let session = AppSession()
        session.enterGuest()
        session.startNewDraft(catalog: catalog)
        session.discardDraft()
        #expect(session.draft == nil)

        session.startNewDraft(catalog: catalog)
        session.signOut()
        #expect(session.draft == nil)
    }
}
