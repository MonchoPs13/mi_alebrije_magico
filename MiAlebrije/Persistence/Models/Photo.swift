import AlebrijeCore
import Foundation
import SwiftData

extension SchemaV1 {
    /// A photo taken in ¡A Jugar! (PDF §5 Screen 7, §7): a 1080 × 1440 JPEG and a 480 × 640 thumbnail.
    ///
    /// It keeps a copy of the alebrije's name and has no link to the alebrije, so it survives the alebrije's
    /// deletion (PDF §5 Screen 8).
    @Model
    final class Photo {
        /// Identity; also names the image files.
        @Attribute(.unique) var id: UUID
        /// The photo, relative to Application Support: `FileLayout.photo(_:)`.
        var imagePath: String
        /// The thumbnail: `FileLayout.photoThumbnail(_:)`.
        var thumbnailPath: String
        /// The alebrije's name when the photo was taken.
        var alebrijeName: String
        /// Catalog ID of the background, such as `"scene_ofrenda"`.
        var sceneID: String
        /// When it was taken; "Mis fotos" shows the newest first.
        var createdAt: Date
        /// The profile it belongs to.
        var owner: Profile?

        /// Creates a photo row. `Library.savePhoto` writes the images first.
        /// - Parameters:
        ///   - id: Identity.
        ///   - alebrijeName: The alebrije's name.
        ///   - sceneID: Catalog ID of the background.
        ///   - owner: The profile.
        ///   - now: When it was taken.
        init(id: UUID = UUID(), alebrijeName: String, sceneID: String, owner: Profile?, now: Date = .now) {
            self.id = id
            self.imagePath = FileLayout.photo(id)
            self.thumbnailPath = FileLayout.photoThumbnail(id)
            self.alebrijeName = alebrijeName
            self.sceneID = sceneID
            self.createdAt = now
            self.owner = owner
        }
    }
}
