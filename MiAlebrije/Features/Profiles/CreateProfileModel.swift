import AlebrijeCore
import Foundation
import Observation

/// The logic of "¡Crea tu perfil!" (PDF §5 Screen 2 State A), apart from its view so tests can drive it.
///
/// It holds the chosen avatar and the typed name, keeps the name to 12 characters, and turns
/// `Library.createProfile` errors into the ghost's message. What the child types is never logged.
@MainActor
@Observable
final class CreateProfileModel {
    /// The avatars to choose from, in catalog order.
    let avatarIDs: [String]
    /// The chosen avatar.
    var selectedAvatarID: String
    /// The typed name, never longer than ``NameValidator/Limits/profile``.
    var name = "" {
        didSet {
            if name.count > NameValidator.Limits.profile {
                name = String(name.prefix(NameValidator.Limits.profile))
            }
        }
    }
    /// The ghost's message after a failed try, a String Catalog key; `nil` when there's nothing to say.
    private(set) var messageKey: String?
    /// Goes up each time "¡A crear!" is tapped with no name, so the field shakes.
    private(set) var emptyAttempts = 0

    /// Creates the model with one avatar preselected.
    /// - Parameters:
    ///   - avatarIDs: The catalog's avatar IDs; there are always some (`CatalogValidator`).
    ///   - pick: Chooses the preselected avatar; random in the app, fixed in tests.
    init(avatarIDs: [String], pick: ([String]) -> String? = { $0.randomElement() }) {
        self.avatarIDs = avatarIDs
        selectedAvatarID = pick(avatarIDs) ?? avatarIDs.first ?? ""
    }

    /// "¡A crear!": saves the profile, or explains why not.
    /// - Parameter library: Where profiles are saved.
    /// - Returns: The new profile, or `nil` when the name or the save failed (``messageKey`` then says why).
    func create(in library: Library) -> Profile? {
        do {
            let profile = try library.createProfile(name: name, avatarID: selectedAvatarID)
            messageKey = nil
            return profile
        } catch {
            if case .name(.empty) = error {
                emptyAttempts += 1
            }
            messageKey = error.messageKey
            return nil
        }
    }
}
