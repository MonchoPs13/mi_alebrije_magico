import Foundation

/// A screen above Mi Galería in the navigation stack (PDF §4, §8 "Navigation").
///
/// Mi Galería (Screen 3) is the stack's root, so it has no case: an empty path means "at the gallery".
/// Loading (Screen 1) and profiles (Screen 2) sit outside the stack, in the app's root switch. The alebrije
/// picker, the parental gate and Control parental are sheets, not routes.
public enum Route: Hashable, Codable, Sendable {
    /// Screen 4, ¡Arma tu Alebrije!
    case builder
    /// Screen 5, ¡A decorar!
    case decorator
    /// Screen 6, ¡Listo para la Ofrenda!
    case ofrenda
    /// Screen 8, Mis fotos.
    case photos
    /// Screen 7, ¡A Jugar!, with what to play with and the screen "← Atrás" returns to.
    case play(PlaySubject, source: PlaySource)

    /// Whether this is one of the workshop screens (4, 5, 6) that edit the draft.
    public var isWorkshop: Bool {
        switch self {
        case .builder, .decorator, .ofrenda: true
        case .photos, .play: false
        }
    }
}

/// What ¡A Jugar! shows.
public enum PlaySubject: Hashable, Codable, Sendable {
    /// A saved alebrije.
    case alebrije(UUID)
    /// The unsaved workshop draft. Only guests get here: they can play without saving (PDF §5 Screen 6).
    case draft
}

/// The screen ¡A Jugar! was opened from; "← Atrás" returns there (PDF §5 Screen 7).
public enum PlaySource: Hashable, Codable, Sendable {
    /// Screen 6, after ¡A Jugar!
    case ofrenda
    /// Screen 3, from an alebrije's action bar.
    case gallery
    /// Screen 8, through "Tomar nueva foto".
    case photos
}
