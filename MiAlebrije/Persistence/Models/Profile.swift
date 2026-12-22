import AlebrijeCore
import Foundation
import SwiftData

extension SchemaV1 {
    /// A child's profile: a name and an avatar, with everything they made (PDF §7). Up to 6 per device.
    ///
    /// Deleting a profile deletes its alebrijes and photos too (cascade). Their image files are deleted by
    /// `Library`, never by the model.
    @Model
    final class Profile {
        /// Identity.
        @Attribute(.unique) var id: UUID
        /// The name the child typed, 1–12 letters (`NameValidator`).
        var name: String
        /// The name without case or accents (`NameValidator.fold`), so "Sofía" and "sofia" can be found as the same
        /// name in a query. Not in the PDF; SPEC-persistence §2.1.
        var nameKey: String
        /// Catalog ID of the avatar, such as `"avatar_xolo"`.
        var avatarID: String
        /// When the profile was made.
        var createdAt: Date
        /// When it was last picked in "¿Quién juega?"; the list shows the newest first.
        var lastUsedAt: Date
        /// The profile's alebrijes; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \Alebrije.owner) var alebrijes: [Alebrije] = []
        /// The profile's photos; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \Photo.owner) var photos: [Photo] = []

        /// Creates a profile. Check the name with `Library.createProfile`, which enforces the rules.
        /// - Parameters:
        ///   - id: Identity.
        ///   - name: An already validated name.
        ///   - avatarID: Catalog ID of the avatar.
        ///   - now: The creation time.
        init(id: UUID = UUID(), name: String, avatarID: String, now: Date = .now) {
            self.id = id
            self.name = name
            self.nameKey = NameValidator.fold(name)
            self.avatarID = avatarID
            self.createdAt = now
            self.lastUsedAt = now
        }
    }
}
