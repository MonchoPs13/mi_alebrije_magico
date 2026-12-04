import Foundation

/// Finds image files that no database row points to, so they can be deleted on launch (PDF §12 "Data safety").
///
/// Saves write image files first and the database row second. If the app is killed in between, a file is left
/// without a row; this cleans it up. Only the app's own folders are considered: anything outside `Thumbnails/`
/// and `Photos/` (the store, its `-wal` and `-shm` files, system files) is never reported, so a mistake here
/// can't delete the database.
public enum OrphanFinder {
    /// The files to delete.
    /// - Parameters:
    ///   - onDisk: Paths relative to Application Support, e.g. from listing `Thumbnails/` and `Photos/`.
    ///   - alebrijeIDs: IDs of every saved alebrije, across all profiles.
    ///   - photoIDs: IDs of every saved photo, across all profiles.
    /// - Returns: Paths in the app's folders whose row is gone, or that don't follow ``FileLayout``; sorted.
    public static func orphans(onDisk: [String], alebrijeIDs: Set<UUID>, photoIDs: Set<UUID>) -> [String] {
        onDisk.filter { path in
            guard isInManagedFolder(path) else { return false }
            switch FileLayout.owner(of: path) {
            case .alebrijeThumbnail(let id): return !alebrijeIDs.contains(id)
            case .photo(let id), .photoThumbnail(let id): return !photoIDs.contains(id)
            case nil: return true
            }
        }
        .sorted()
    }

    private static func isInManagedFolder(_ path: String) -> Bool {
        path.hasPrefix(FileLayout.thumbnailsFolder + "/") || path.hasPrefix(FileLayout.photosFolder + "/")
    }
}
