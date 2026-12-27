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
/// router.openWorkshop()          // "+ Crear Alebrije", "Editar" (after starting the draft)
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

    /// Opens Screen 4 on top of the gallery ("+ Crear Alebrije", "Editar"). Start the session's draft first.
    func openWorkshop() {
        navigation.openWorkshop()
    }

    /// "Siguiente →": Screen 4 → 5 → 6.
    func next() {
        navigation.next()
    }

    /// Whether "🏠 Galería" can leave now or must ask "¿Salir sin guardar?" first.
    /// - Parameter hasUnsavedChanges: Whether the draft has unsaved changes.
    /// - Returns: `.confirmDiscard` only in the workshop with unsaved changes.
    func galleryRequest(hasUnsavedChanges: Bool) -> GalleryRequest {
        navigation.galleryRequest(hasUnsavedChanges: hasUnsavedChanges)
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
        sheet = nil
    }
}
