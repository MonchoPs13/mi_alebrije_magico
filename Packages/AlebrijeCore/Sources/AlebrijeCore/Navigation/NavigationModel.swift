/// The navigation rules for everything above Mi Galería: the logic behind the app's `@Observable Router`.
///
/// The app binds `NavigationStack(path:)` to ``path``, with Mi Galería as the root view. Two kinds of
/// "going back" are kept apart on purpose (PDF §3 "Consistent navigation"):
/// - "🏠 Galería" always jumps to the gallery: ``goToGallery()``.
/// - "← Anterior" and "← Atrás" step back one screen: ``back()``. ¡A Jugar! is pushed on top of the
///   screen it was opened from, so stepping back always returns to that source (Screen 6, 3 or 8).
public struct NavigationModel: Hashable, Codable, Sendable {
    /// The screens above the gallery, bottom to top. Empty means the gallery is showing.
    public private(set) var path: [Route]

    /// Creates a model showing the gallery, or a given stack (for previews and tests).
    /// - Parameter path: Screens above the gallery.
    public init(path: [Route] = []) {
        self.path = path
    }

    /// The screen on top, or `nil` when the gallery is showing.
    public var top: Route? {
        path.last
    }

    /// Whether the child is on Screen 4, 5 or 6.
    public var isInWorkshop: Bool {
        top?.isWorkshop ?? false
    }

    /// Whether "🏠 Galería" can go straight away, or must first ask "¿Salir sin guardar?" (PDF §3).
    /// - Parameter hasUnsavedChanges: The draft's ``DraftState/hasUnsavedChanges``.
    /// - Returns: ``GalleryRequest/confirmDiscard`` only in the workshop with unsaved changes.
    public func galleryRequest(hasUnsavedChanges: Bool) -> GalleryRequest {
        isInWorkshop && hasUnsavedChanges ? .confirmDiscard : .go
    }

    /// "🏠 Galería", "Sí, salir", Terminar ✔, "Salir" of a sheet: back to Mi Galería.
    public mutating func goToGallery() {
        path = []
    }

    /// "← Anterior" (Screens 5, 6) and "← Atrás" (Screen 7): one screen back. Does nothing at the gallery.
    public mutating func back() {
        _ = path.popLast()
    }

    /// "+ Crear Alebrije" or Editar: open Screen 4 on top of the gallery, from wherever the child is.
    ///
    /// Also used by the "¡Primero crea un alebrije!" sheet in Mis fotos, so Terminar ✔ lands in the gallery
    /// as usual. The caller sets up the draft first.
    public mutating func openWorkshop() {
        path = [.builder]
    }

    /// "Siguiente →": Screen 4 → 5 → 6. Does nothing elsewhere.
    public mutating func next() {
        switch top {
        case .builder: path.append(.decorator)
        case .decorator: path.append(.ofrenda)
        default: break
        }
    }

    /// Terminar ✔ after saving: leave the workshop for the gallery, where the new tile pulses.
    public mutating func finishWorkshop() {
        goToGallery()
    }

    /// "📷 Mis Fotos" from the gallery.
    public mutating func openPhotos() {
        path = [.photos]
    }

    /// Opens ¡A Jugar! on top of the current screen, remembering it as the source for "← Atrás".
    ///
    /// Allowed from the gallery, Screen 6 and Mis fotos, the three entry points in PDF §4. Elsewhere it does
    /// nothing and returns `false`.
    /// - Parameter subject: The alebrije to play with.
    /// - Returns: Whether ¡A Jugar! was opened.
    @discardableResult
    public mutating func play(_ subject: PlaySubject) -> Bool {
        let source: PlaySource
        switch top {
        case nil: source = .gallery
        case .ofrenda: source = .ofrenda
        case .photos: source = .photos
        case .builder, .decorator, .play: return false
        }
        path.append(.play(subject, source: source))
        return true
    }

    /// Where Screen 1 sends the child (PDF §5 Screen 1). Never straight into the last profile, because
    /// siblings share devices.
    /// - Parameter profileCount: Number of saved profiles.
    /// - Returns: Screen 2 in "create" or "¿Quién juega?" state.
    public static func launchDestination(profileCount: Int) -> LaunchDestination {
        profileCount == 0 ? .createProfile : .pickProfile
    }
}

/// What "🏠 Galería" should do.
public enum GalleryRequest: Hashable, Sendable {
    /// Go to the gallery now.
    case go
    /// Ask "¿Salir sin guardar? Tu alebrije se perderá" first, with "Sí, salir" and "Seguir creando".
    case confirmDiscard
}

/// Screen 2's state after loading.
public enum LaunchDestination: Hashable, Sendable {
    /// State A, "¡Crea tu perfil!": there are no profiles yet.
    case createProfile
    /// State B, "¿Quién juega?": pick one of the existing profiles.
    case pickProfile
}
