import AlebrijeCore
import Foundation
import Observation

/// The alebrije being built or edited across Screens 4, 5 and 6 (PDF §7 "In-memory state", SPEC-builder §2.1).
///
/// A thin observable wrapper around the core's `DraftState`, which holds every rule: part swaps reset that
/// part's decoration and clear undo, decoration can be undone 30 times, and "unsaved" means "differs from what
/// was saved". Nothing here is written to disk; Screen 6 saves through `Library` and then calls
/// ``markSaved(alebrijeID:)``.
///
/// ```swift
/// session.startNewDraft(catalog: catalog)               // "+ Crear Alebrije"
/// try draft.apply(.replacePart(.head, "head_xolo"))     // Screen 4 carousel
/// draft.hasUnsavedChanges                               // "¿Salir sin guardar?"
/// ```
///
/// `AppSession` owns the one draft, so signing out drops it.
@MainActor
@Observable
final class AlebrijeDraft {
    /// The design, its undo history and its save status.
    private(set) var state: DraftState

    /// A new alebrije with the catalog's default part in every slot, so the creature is always complete.
    /// - Parameter catalog: Where the default parts come from.
    init(newFrom catalog: Catalog) {
        state = DraftState(new: .default(from: catalog))
    }

    /// A saved alebrije, to edit. Its design is resolved against the catalog first, so a part the catalog no
    /// longer has becomes the default part instead of breaking the screen. The repaired design counts as the
    /// saved one: opening and leaving asks nothing.
    /// - Parameters:
    ///   - id: The saved alebrije's ID; saving updates it instead of creating a copy.
    ///   - config: Its saved design.
    ///   - catalog: The catalog to resolve against.
    init(editing id: UUID, config: AlebrijeConfig, catalog: Catalog) {
        state = DraftState(editing: id, config: catalog.resolve(config).config)
    }

    /// The design as it is now.
    var config: AlebrijeConfig { state.config }

    /// The saved alebrije this draft writes to, or `nil` for one that was never saved.
    var alebrijeID: UUID? { state.alebrijeID }

    /// Whether leaving now would lose work ("¿Salir sin guardar?").
    var hasUnsavedChanges: Bool { state.hasUnsavedChanges }

    /// Whether Terminar ✔ has anything to save.
    var needsSave: Bool { state.needsSave }

    /// Whether Deshacer has anything to undo.
    var canUndo: Bool { state.canUndo }

    /// Applies one editing action.
    /// - Parameter change: The action.
    /// - Throws: `EditError.stickerLimitReached` when adding a 31st sticker; the draft is unchanged.
    func apply(_ change: DraftChange) throws(EditError) {
        try state.apply(change)
    }

    /// Restores the design from before the last decoration action (Deshacer).
    func undo() {
        state.undo()
    }

    /// Records that the current design was saved.
    /// - Parameter alebrijeID: The ID it was saved under.
    func markSaved(alebrijeID: UUID) {
        state.markSaved(alebrijeID: alebrijeID)
    }
}
