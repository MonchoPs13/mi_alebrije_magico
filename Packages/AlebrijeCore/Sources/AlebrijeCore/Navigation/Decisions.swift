import Foundation

/// What "Tomar nueva foto" does (PDF §5 Screen 8 table).
public enum TakePhotoDecision: Hashable, Sendable {
    /// Guests can't keep photos: show "¡Crea tu perfil para guardar!".
    case needsProfile
    /// No saved alebrijes: show "¡Primero crea un alebrije!" with "+ Crear Alebrije".
    case createFirst
    /// Exactly one: open ¡A Jugar! with it directly.
    case play(UUID)
    /// Two or more: show "¿A qué alebrije quieres fotografiar?".
    case pickAlebrije

    /// Decides what "Tomar nueva foto" does.
    /// - Parameters:
    ///   - isGuest: Whether the child is playing as a guest.
    ///   - alebrijeIDs: The profile's saved alebrijes.
    /// - Returns: The decision.
    public static func decide(isGuest: Bool, alebrijeIDs: [UUID]) -> TakePhotoDecision {
        if isGuest { return .needsProfile }
        switch alebrijeIDs.count {
        case 0: return .createFirst
        case 1: return .play(alebrijeIDs[0])
        default: return .pickAlebrije
        }
    }
}

/// Rules about how many profiles a device holds (PDF §5 Screen 2).
public enum ProfileRules {
    /// Most profiles on one device.
    public static let maxProfiles = 6

    /// Whether another profile can be created, which also decides whether the "+ Nuevo perfil" bubble shows.
    /// - Parameter count: Current number of profiles.
    /// - Returns: `true` while there are fewer than ``maxProfiles``.
    public static func canCreate(count: Int) -> Bool {
        count < maxProfiles
    }
}
