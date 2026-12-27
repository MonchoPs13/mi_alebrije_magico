import AlebrijeCore
import Foundation
import Observation

/// Where the child is above Mi Galería, and which sheet is open (PDF §4, §8 "Navigation").
///
/// It wraps the core's `NavigationModel`, which holds the rules (Screen 4 → 5 → 6, where "← Atrás" returns,
/// "Galería" goes straight home) and is tested on Linux. Screens call the intent methods; none of them edits
/// the path. The gallery's `NavigationStack` binds to `path`.
///
/// ```swift
/// router.openWorkshop()          // "+ Crear Alebrije", "Editar"
/// router.play(.alebrije(id))     // "¡A Jugar!" from the gallery
/// router.present(.parental)      // "Papás"
/// ```
@MainActor
@Observable
final class Router {
    /// A screen shown as a sheet instead of being pushed (PDF §4: the photo picker and the parental gate are
    /// sheets).
    enum Sheet: String, Hashable, Identifiable {
        /// Screen 2 State A, from the guest banner's "Crear perfil".
        case createProfile
        /// "Papás": the parental gate, then Control parental (built by `parental`).
        case parental

        var id: String { rawValue }
    }

    /// The navigation rules and the current path.
    private(set) var navigation = NavigationModel()

    /// The open sheet, if any.
    var sheet: Sheet?
    /// The saved alebrije "Editar" opened the workshop on; `nil` for a new one.
    private(set) var editingAlebrijeID: UUID?

    /// The screens above the gallery, for the `NavigationStack`. Setting it only steps back: that is how the
    /// system reports a back swipe. Screens never push through it.
    var path: [Route] {
        get { navigation.path }
        set {
            while navigation.path.count > newValue.count {
                navigation.back()
            }
        }
    }

    /// Starts at the gallery with no sheet.
    init() {}

    /// Opens Screen 4 on top of the gallery ("+ Crear Alebrije", "Editar").
    func openWorkshop() {
        editingAlebrijeID = nil
        navigation.openWorkshop()
    }

    /// "Editar" in the gallery: opens the workshop on a saved alebrije. The builder reads ``editingAlebrijeID``
    /// to load it.
    /// - Parameter id: The alebrije.
    func edit(_ id: UUID) {
        navigation.openWorkshop()
        editingAlebrijeID = id
    }

    /// Opens Mis fotos (Screen 8).
    func openPhotos() {
        navigation.openPhotos()
    }

    /// Opens ¡A Jugar! (Screen 7), remembering where "← Atrás" returns.
    /// - Parameter subject: A saved alebrije, or the guest's draft.
    /// - Returns: Whether it opened; it can't from Screens 4, 5 or 7.
    @discardableResult
    func play(_ subject: PlaySubject) -> Bool {
        navigation.play(subject)
    }

    /// Goes straight to Mi Galería ("🏠 Galería").
    func goToGallery() {
        navigation.goToGallery()
    }

    /// Steps back one screen ("← Anterior", "← Atrás").
    func back() {
        navigation.back()
    }

    /// Opens a sheet.
    /// - Parameter sheet: The sheet.
    func present(_ sheet: Sheet) {
        self.sheet = sheet
    }

    /// Closes the open sheet.
    func dismissSheet() {
        sheet = nil
    }

    /// Back to the gallery with no sheet, as when someone else starts playing.
    func reset() {
        navigation = NavigationModel()
        editingAlebrijeID = nil
        sheet = nil
    }
}
