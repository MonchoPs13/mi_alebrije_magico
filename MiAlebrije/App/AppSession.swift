import AlebrijeCore
import Foundation
import Observation
import os

/// Who is playing right now: a profile, a guest, or nobody yet (PDF §7 "In-memory state").
///
/// It lives for the app run and is shared through the environment. `RootView` shows the profiles screen while
/// nobody plays and the gallery once someone does.
///
/// ```swift
/// session.signIn(profile, library: library)   // "¿Quién juega?" → Xóchitl
/// session.enterGuest()                        // "O jugar como invitado"
/// session.signOut()                           // "Salir"
/// ```
///
/// It keeps the profile's ID, not the SwiftData object, so a deleted profile can't be left half alive here.
///
/// It also holds the workshop's draft (``draft``), so the draft ends with the session.
@MainActor
@Observable
final class AppSession {
    /// Who plays.
    enum Player: Hashable {
        /// A saved profile, by ID.
        case profile(UUID)
        /// A guest: nothing is saved (PDF §5 Screen 3).
        case guest
    }

    /// Who plays, or `nil` before anyone is picked.
    private(set) var player: Player?

    /// The alebrije saved last, whose gallery tile pulses once when the gallery appears (PDF §5 Screen 3).
    /// The workshop sets it when it saves; the gallery clears it after the pulse.
    var lastSavedAlebrijeID: UUID?

    /// The alebrije being built or edited in the workshop (Screens 4–6), or `nil` outside it.
    private(set) var draft: AlebrijeDraft?

    /// The active profile's ID, or `nil` for a guest or nobody.
    var profileID: UUID? {
        if case .profile(let id) = player { id } else { nil }
    }

    /// Whether a guest is playing.
    var isGuest: Bool { player == .guest }

    /// Starts an empty session.
    init() {}

    /// Makes a profile the one playing and moves it to the front of "¿Quién juega?".
    ///
    /// Playing doesn't depend on that order being saved: if it can't be, the problem is logged and the child
    /// plays anyway.
    /// - Parameters:
    ///   - profile: The profile.
    ///   - library: Saves the profile's last use.
    ///   - now: The time of use.
    func signIn(_ profile: Profile, library: Library, now: Date = .now) {
        do {
            try library.markUsed(profile, now: now)
        } catch {
            Self.logger.error("Couldn't save the profile's last use: \(String(describing: error), privacy: .public)")
        }
        player = .profile(profile.id)
    }

    /// Plays as a guest.
    func enterGuest() {
        player = .guest
    }

    /// Nobody plays any more ("Salir", PDF §5 Screen 3). Any draft is dropped.
    func signOut() {
        player = nil
        lastSavedAlebrijeID = nil
        draft = nil
    }

    /// "+ Crear Alebrije": starts a new draft with the default parts, replacing any other.
    /// - Parameter catalog: Where the default parts come from.
    func startNewDraft(catalog: Catalog) {
        draft = AlebrijeDraft(newFrom: catalog)
    }

    /// "Editar": starts a draft on a saved alebrije, replacing any other.
    /// - Parameters:
    ///   - id: The alebrije's ID.
    ///   - config: Its saved design.
    ///   - catalog: The catalog to resolve the design against.
    func startEditing(_ id: UUID, config: AlebrijeConfig, catalog: Catalog) {
        draft = AlebrijeDraft(editing: id, config: config, catalog: catalog)
    }

    /// Drops the draft: "Sí, salir", leaving the workshop with nothing unsaved, or the gallery appearing.
    func discardDraft() {
        draft = nil
    }

    private static let logger = Logger(subsystem: "com.example.mialebrije", category: "session")
}
