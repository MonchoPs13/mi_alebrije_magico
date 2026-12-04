import Foundation

/// All content the app can offer: parts, colors, patterns, shines, stickers, scenes, avatars, facts and
/// names, loaded from the bundled `catalog.json` (PDF §6 "Content catalog").
///
/// Adding content means adding art and a catalog entry, with no code changes. A `Catalog` value is always
/// valid: ``decode(_:)`` rejects any catalog with error-level issues, so every slot has a default part and
/// every body has all three poses. See `docs/architecture/catalog.md`.
public struct Catalog: Sendable {
    /// The `catalog.json` schema version this app reads.
    public static let supportedSchemaVersion = 1

    /// Every part, in file order.
    public let parts: [PartDefinition]
    /// Paint colors, in tray order.
    public let colors: [PaintColor]
    /// Patterns, in tray order.
    public let patterns: [PatternDefinition]
    /// Shine effects, in tray order.
    public let shines: [ShineDefinition]
    /// Stickers, in tray order.
    public let stickers: [StickerDefinition]
    /// Backgrounds for ¡A Jugar!, in panel order. The first is the one Screen 7 opens on.
    public let scenes: [SceneDefinition]
    /// Profile avatars, in picker order.
    public let avatars: [AvatarDefinition]
    /// String Catalog keys of the "¿Sabías que…?" facts.
    public let factKeys: [String]
    /// Names for the dice button on Screen 6.
    public let randomNames: [String]

    private let defaults: SlotDefaults
    private let partsByID: [String: PartDefinition]
    private let colorsByID: [String: PaintColor]
    private let patternIDs: Set<String>
    private let shineIDs: Set<String>
    private let stickerIDs: Set<String>
    private let warnings: [CatalogIssue]

    /// Loads a catalog.
    /// - Parameter data: The contents of `catalog.json`.
    /// - Returns: A catalog that is guaranteed to resolve any design.
    /// - Throws: ``CatalogError/malformed(path:reason:)`` when the JSON has the wrong shape,
    ///   ``CatalogError/invalid(_:)`` with every error-level issue when it breaks catalog rules.
    public static func decode(_ data: Data) throws(CatalogError) -> Catalog {
        let file = try CatalogFile.decode(data)
        let issues = CatalogValidator.issues(in: file)
        let errors = issues.filter { $0.severity == .error }
        guard errors.isEmpty, let catalog = Catalog(validated: file, warnings: issues) else {
            throw .invalid(errors)
        }
        return catalog
    }

    /// Every problem in a catalog, errors and warnings, without throwing. Used by `catalog-lint`.
    /// - Parameter data: The contents of `catalog.json`.
    /// - Returns: All issues; empty means the catalog is complete and valid.
    public static func lint(_ data: Data) -> [CatalogIssue] {
        do {
            return CatalogValidator.issues(in: try CatalogFile.decode(data))
        } catch {
            switch error {
            case .malformed(let path, let reason): return [CatalogIssue(.error, at: path, reason)]
            case .invalid(let issues): return issues
            }
        }
    }

    /// Warnings about this catalog, such as content counts that differ from the PDF §9 list.
    /// There are never errors: a catalog with errors can't be created.
    /// - Returns: The warnings found when the catalog was loaded.
    public func validate() -> [CatalogIssue] {
        warnings
    }

    /// The parts that fit `slot`, in file order.
    /// - Parameter slot: The slot to list.
    /// - Returns: The parts for that slot's carousel.
    public func parts(in slot: PartSlot) -> [PartDefinition] {
        parts.filter { $0.slot == slot }
    }

    /// Looks up a part by ID.
    /// - Parameter id: A part ID.
    /// - Returns: The part, or `nil` if the catalog has no such part.
    public func part(_ id: String) -> PartDefinition? {
        partsByID[id]
    }

    /// The part a new alebrije starts with in `slot` (PDF §5 Screen 4), also used when a saved ID is gone.
    /// - Parameter slot: The slot.
    /// - Returns: The default part, which always exists.
    public func defaultPart(for slot: PartSlot) -> PartDefinition {
        defaults[slot]
    }

    /// The ID of ``defaultPart(for:)``.
    /// - Parameter slot: The slot.
    /// - Returns: The default part's ID.
    public func defaultPartID(for slot: PartSlot) -> String {
        defaults[slot].id
    }

    /// Looks up a paint color by ID.
    /// - Parameter id: A color ID.
    /// - Returns: The color, or `nil` if the catalog has no such color.
    public func color(_ id: String) -> PaintColor? {
        colorsByID[id]
    }

    /// Whether `id` is a pattern in this catalog.
    /// - Parameter id: A pattern ID.
    /// - Returns: `true` if the pattern exists.
    public func hasPattern(_ id: String) -> Bool { patternIDs.contains(id) }

    /// Whether `id` is a shine effect in this catalog.
    /// - Parameter id: A shine ID.
    /// - Returns: `true` if the shine exists.
    public func hasShine(_ id: String) -> Bool { shineIDs.contains(id) }

    /// Whether `id` is a sticker in this catalog.
    /// - Parameter id: A sticker ID.
    /// - Returns: `true` if the sticker exists.
    public func hasSticker(_ id: String) -> Bool { stickerIDs.contains(id) }

    /// The scene ¡A Jugar! always opens on (PDF §5 Screen 7): the first scene, the Ofrenda.
    public var defaultScene: SceneDefinition {
        scenes[0]
    }

    private init?(validated file: CatalogFile, warnings: [CatalogIssue]) {
        let partsByID = Dictionary(file.parts.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let head = file.defaults[.head].flatMap({ partsByID[$0] }),
            let body = file.defaults[.body].flatMap({ partsByID[$0] }),
            let wings = file.defaults[.wings].flatMap({ partsByID[$0] }),
            let tail = file.defaults[.tail].flatMap({ partsByID[$0] }),
            !file.scenes.isEmpty
        else { return nil }

        let colors = file.colors.compactMap { entry in
            RGBA(hex: entry.hex).map { PaintColor(id: entry.id, hex: entry.hex, rgba: $0) }
        }
        self.parts = file.parts
        self.colors = colors
        self.patterns = file.patterns
        self.shines = file.shines
        self.stickers = file.stickers
        self.scenes = file.scenes
        self.avatars = file.avatars
        self.factKeys = file.facts
        self.randomNames = file.randomNames
        self.defaults = SlotDefaults(head: head, body: body, wings: wings, tail: tail)
        self.partsByID = partsByID
        self.colorsByID = Dictionary(colors.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.patternIDs = Set(file.patterns.map(\.id))
        self.shineIDs = Set(file.shines.map(\.id))
        self.stickerIDs = Set(file.stickers.map(\.id))
        self.warnings = warnings
    }
}

/// The default part for each slot. A struct rather than a dictionary so a lookup can't fail.
private struct SlotDefaults: Sendable {
    let head: PartDefinition
    let body: PartDefinition
    let wings: PartDefinition
    let tail: PartDefinition

    subscript(slot: PartSlot) -> PartDefinition {
        switch slot {
        case .head: head
        case .body: body
        case .wings: wings
        case .tail: tail
        }
    }
}
