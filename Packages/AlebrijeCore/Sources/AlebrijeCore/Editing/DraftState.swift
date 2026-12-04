import Foundation

/// One editing action in the workshop (Screens 4 and 5).
public enum DraftChange: Hashable, Sendable {
    /// Swap one part (Screen 4 carousel). Not undoable.
    case replacePart(PartSlot, String?)
    /// Swap every part (Screen 4 Sorpresa). Not undoable.
    case replaceParts(PartSelection)
    /// Paint a region (Pintar).
    case fill(RegionKey, colorID: String)
    /// Set or remove a region's pattern (Patrones).
    case pattern(RegionKey, patternID: String?, colorID: String?)
    /// Turn a region's shine on or off (Brillo).
    case shine(RegionKey, shineID: String)
    /// Place a sticker (Flores).
    case addSticker(Sticker)
    /// Move, resize or rotate a sticker.
    case updateSticker(Sticker)
    /// Delete a sticker.
    case removeSticker(Sticker.ID)
    /// Borrar todo: remove all decoration.
    case clearDecoration

    /// Whether the change swaps parts. Part changes clear the undo history.
    public var changesParts: Bool {
        switch self {
        case .replacePart, .replaceParts: true
        default: false
        }
    }
}

/// The alebrije being built or edited across Screens 4, 5 and 6, with its undo history and save status.
///
/// This is the logic behind the app's `@Observable AlebrijeDraft` (module `builder`). It lives from
/// "+ Crear Alebrije" or Editar until the child leaves the workshop (PDF §7 "In-memory state").
///
/// Undo rules: decoration changes, including Borrar todo, can be undone, up to 30 steps. Swapping a part
/// clears the history, because undo belongs to Screen 5 and an old snapshot would bring back an old part.
public struct DraftState: Hashable, Sendable {
    /// Most undo steps (PDF §5 Screen 5).
    public static let undoLimit = 30

    /// The design as it is now.
    public private(set) var config: AlebrijeConfig
    /// The saved alebrije this draft writes to, or `nil` for a new alebrije that hasn't been saved yet.
    /// After the first save it's set, so saving again updates the same alebrije instead of creating a copy.
    public private(set) var alebrijeID: UUID?
    /// The design as last saved (or as loaded, when editing). `nil` for a never-saved new alebrije.
    private var savedConfig: AlebrijeConfig?
    /// The design the draft started from, used to tell whether a new draft was touched.
    private let startingConfig: AlebrijeConfig
    private var history = UndoStack<AlebrijeConfig>(capacity: undoLimit)

    /// Starts a new alebrije (gallery "+ Crear Alebrije").
    /// - Parameter config: The starting design, usually ``AlebrijeConfig/default(from:)``.
    public init(new config: AlebrijeConfig) {
        self.config = config
        self.startingConfig = config
        self.alebrijeID = nil
        self.savedConfig = nil
    }

    /// Starts editing a saved alebrije (gallery Editar).
    /// - Parameters:
    ///   - id: The saved alebrije's ID.
    ///   - config: Its design, already resolved against the catalog.
    public init(editing id: UUID, config: AlebrijeConfig) {
        self.config = config
        self.startingConfig = config
        self.alebrijeID = id
        self.savedConfig = config
    }

    /// Whether the design differs from what's saved, so leaving would lose work ("¿Salir sin guardar?").
    ///
    /// For a new alebrije that was never saved, this is `true` once anything changed from the starting
    /// design. Undoing back to the saved design makes it `false` again.
    public var hasUnsavedChanges: Bool {
        config != (savedConfig ?? startingConfig)
    }

    /// Whether saving would write anything: there are unsaved changes, or the alebrije was never saved.
    /// Terminar ✔ saves only when this is `true` (PDF "Decisions"); ¡Guardar! and ¡A Jugar! always save.
    public var needsSave: Bool {
        hasUnsavedChanges || alebrijeID == nil
    }

    /// Whether Deshacer has anything to undo.
    public var canUndo: Bool {
        history.canUndo
    }

    /// Applies one action.
    ///
    /// An action that changes nothing (repainting with the same color, picking the current part) records
    /// nothing. Decoration actions record an undo step; part swaps clear the history.
    /// - Parameter change: The action.
    /// - Throws: ``EditError/stickerLimitReached`` when adding a 31st sticker. The draft is unchanged.
    public mutating func apply(_ change: DraftChange) throws(EditError) {
        var next = config
        switch change {
        case .replacePart(let slot, let id): next.replacePart(slot, with: id)
        case .replaceParts(let selection): next.replaceParts(with: selection)
        case .fill(let key, let colorID): next.fill(key, colorID: colorID)
        case .pattern(let key, let patternID, let colorID):
            next.applyPattern(key, patternID: patternID, colorID: colorID)
        case .shine(let key, let shineID): next.toggleShine(key, shineID: shineID)
        case .addSticker(let sticker): try next.addSticker(sticker)
        case .updateSticker(let sticker): next.updateSticker(sticker)
        case .removeSticker(let id): next.removeSticker(id: id)
        case .clearDecoration: next.clearDecoration()
        }
        guard next != config else { return }
        if change.changesParts {
            history.removeAll()
        } else {
            history.push(config)
        }
        config = next
    }

    /// Restores the design from before the last decoration action (Deshacer). Does nothing if there is none.
    public mutating func undo() {
        if let previous = history.undo() {
            config = previous
        }
    }

    /// Records that the current design was saved.
    /// - Parameter alebrijeID: The ID the alebrije was saved under. For a new alebrije this is the newly
    ///   created ID; later saves must update it rather than create another.
    public mutating func markSaved(alebrijeID: UUID) {
        self.alebrijeID = alebrijeID
        savedConfig = config
    }
}
