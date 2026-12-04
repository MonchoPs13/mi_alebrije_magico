import Foundation

/// Where the app keeps its files inside Application Support (PDF §7 "Files on disk").
///
/// ```
/// Application Support/
///   MiAlebrije.store                 SwiftData store
///   Thumbnails/{alebrijeID}.png      512 × 512 gallery thumbnail
///   Photos/{photoID}.jpg             1080 × 1440 photo with postcard frame
///   Photos/{photoID}_thumb.jpg       480 × 640 album thumbnail
/// ```
///
/// Paths are relative to Application Support; the database stores only these relative paths.
public enum FileLayout {
    /// The SwiftData store's file name.
    public static let storeFileName = "MiAlebrije.store"
    /// Folder for alebrije thumbnails.
    public static let thumbnailsFolder = "Thumbnails"
    /// Folder for photos and their thumbnails.
    public static let photosFolder = "Photos"

    /// The thumbnail of a saved alebrije.
    /// - Parameter alebrije: The alebrije's ID.
    /// - Returns: `"Thumbnails/<ID>.png"`.
    public static func thumbnail(alebrije: UUID) -> String {
        "\(thumbnailsFolder)/\(alebrije.uuidString).png"
    }

    /// A photo taken in ¡A Jugar!
    /// - Parameter id: The photo's ID.
    /// - Returns: `"Photos/<ID>.jpg"`.
    public static func photo(_ id: UUID) -> String {
        "\(photosFolder)/\(id.uuidString).jpg"
    }

    /// A photo's album thumbnail.
    /// - Parameter id: The photo's ID.
    /// - Returns: `"Photos/<ID>_thumb.jpg"`.
    public static func photoThumbnail(_ id: UUID) -> String {
        "\(photosFolder)/\(id.uuidString)_thumb.jpg"
    }

    /// What a file in the app's folders belongs to, read from its path.
    /// - Parameter path: A path relative to Application Support.
    /// - Returns: The owner, or `nil` if the path doesn't follow the layout.
    public static func owner(of path: String) -> FileOwner? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        let folder = parts[0]
        let name = parts[1]
        if folder == thumbnailsFolder, name.hasSuffix(".png"), let id = UUID(uuidString: String(name.dropLast(4))) {
            return .alebrijeThumbnail(id)
        }
        if folder == photosFolder, name.hasSuffix("_thumb.jpg"), let id = UUID(uuidString: String(name.dropLast(10))) {
            return .photoThumbnail(id)
        }
        if folder == photosFolder, name.hasSuffix(".jpg"), let id = UUID(uuidString: String(name.dropLast(4))) {
            return .photo(id)
        }
        return nil
    }
}

/// The database row a file belongs to.
public enum FileOwner: Hashable, Sendable {
    /// An alebrije's gallery thumbnail.
    case alebrijeThumbnail(UUID)
    /// A photo.
    case photo(UUID)
    /// A photo's album thumbnail.
    case photoThumbnail(UUID)
}
