import Foundation

/// Which gallery tile is selected (PDF §5 Screen 3). At most one; while one is selected, the action bar replaces
/// the two pinned buttons.
///
/// Tapping a tile selects it; tapping it again, the X, or empty space clears it. A selected alebrije that
/// disappears (deleted) clears it too.
struct GallerySelection: Equatable {
    /// The selected alebrije's ID, if any.
    private(set) var selectedID: UUID?

    /// Whether a tile is selected, and so whether the action bar shows.
    var isActive: Bool { selectedID != nil }

    /// A tap on a tile: selects it, or clears the selection when it was already selected.
    /// - Parameter id: The tile's alebrije ID.
    mutating func tap(_ id: UUID) {
        selectedID = selectedID == id ? nil : id
    }

    /// The X or a tap on empty space.
    mutating func clear() {
        selectedID = nil
    }

    /// Clears the selection if its alebrije is no longer listed.
    /// - Parameter ids: The IDs on screen.
    mutating func keep(onlyAmong ids: [UUID]) {
        if let selectedID, !ids.contains(selectedID) {
            self.selectedID = nil
        }
    }
}
