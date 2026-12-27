/// Why an edit was refused. The app answers with a hint from the ghost mascot, never an error message.
public enum EditError: Error, Hashable, Sendable {
    /// The alebrije already has 30 stickers ("¡Ya no caben más flores!", PDF §5 Screen 5).
    case stickerLimitReached
}

/// One part per slot, as chosen by the Sorpresa dice (PDF §5 Screen 4).
public struct PartSelection: Hashable, Sendable {
    /// Head ID.
    public var headID: String
    /// Body ID.
    public var bodyID: String
    /// Wings ID, or `nil` for "Sin alas".
    public var wingsID: String?
    /// Tail ID.
    public var tailID: String

    /// Creates a selection.
    /// - Parameters:
    ///   - headID: Head ID.
    ///   - bodyID: Body ID.
    ///   - wingsID: Wings ID, or `nil` for "Sin alas".
    ///   - tailID: Tail ID.
    public init(headID: String, bodyID: String, wingsID: String?, tailID: String) {
        self.headID = headID
        self.bodyID = bodyID
        self.wingsID = wingsID
        self.tailID = tailID
    }

    /// A random part for every slot, as the Sorpresa button does. Wings may come out as "Sin alas",
    /// which is one of the options in the Alas carousel.
    /// - Parameters:
    ///   - catalog: Where the parts come from.
    ///   - rng: The random source.
    /// - Returns: The chosen parts.
    public static func random(from catalog: Catalog, using rng: inout some RandomNumberGenerator) -> PartSelection {
        func pick(_ slot: PartSlot) -> String {
            catalog.parts(in: slot).randomElement(using: &rng)?.id ?? catalog.defaultPartID(for: slot)
        }
        let wingOptions: [String?] = catalog.parts(in: .wings).map(\.id) + [nil]
        return PartSelection(
            headID: pick(.head),
            bodyID: pick(.body),
            wingsID: wingOptions.randomElement(using: &rng) ?? nil,
            tailID: pick(.tail)
        )
    }

    /// How many times ``surprise(from:current:using:)`` draws before it gives up.
    public static let surpriseAttempts = 10

    /// What the Sorpresa button picks: a random part for every slot that differs from the creature the child
    /// already has, so the button always visibly does something (SPEC-builder §2.3).
    ///
    /// It draws ``random(from:using:)`` up to ``surpriseAttempts`` times and returns the first pick that differs
    /// from `current`. If every draw matches (a catalog with almost no parts), it returns the last draw, which
    /// equals `current`, rather than looping forever.
    /// - Parameters:
    ///   - catalog: Where the parts come from.
    ///   - current: The parts the alebrije has now.
    ///   - rng: The random source.
    /// - Returns: The chosen parts.
    public static func surprise(
        from catalog: Catalog,
        current: PartSelection,
        using rng: inout some RandomNumberGenerator
    ) -> PartSelection {
        var pick = random(from: catalog, using: &rng)
        var attempts = 1
        while pick == current, attempts < surpriseAttempts {
            pick = random(from: catalog, using: &rng)
            attempts += 1
        }
        return pick
    }
}

extension PartSelection {
    /// The parts an alebrije has now.
    /// - Parameter config: The alebrije.
    public init(_ config: AlebrijeConfig) {
        self.init(headID: config.headID, bodyID: config.bodyID, wingsID: config.wingsID, tailID: config.tailID)
    }
}

extension AlebrijeConfig {
    /// A new, undecorated alebrije with the catalog's default part in every slot (PDF §5 Screen 4).
    /// - Parameter catalog: Where the defaults come from.
    /// - Returns: The starting design.
    public static func `default`(from catalog: Catalog) -> AlebrijeConfig {
        AlebrijeConfig(
            headID: catalog.defaultPartID(for: .head),
            bodyID: catalog.defaultPartID(for: .body),
            wingsID: catalog.defaultPartID(for: .wings),
            tailID: catalog.defaultPartID(for: .tail)
        )
    }

    /// Swaps the part in one slot.
    ///
    /// The new part starts undecorated: that slot's region styles and stickers are removed (PDF §5 Screen 4).
    /// Choosing the part that's already there changes nothing, so decoration survives a trip back to Screen 4.
    /// `nil` means "Sin alas" and is only accepted for ``PartSlot/wings``; for other slots it does nothing.
    /// - Parameters:
    ///   - slot: The slot to change.
    ///   - partID: The new part's catalog ID.
    public mutating func replacePart(_ slot: PartSlot, with partID: String?) {
        guard partID != self.partID(for: slot), partID != nil || slot == .wings else { return }
        switch slot {
        case .head: headID = partID ?? headID
        case .body: bodyID = partID ?? bodyID
        case .wings: wingsID = partID
        case .tail: tailID = partID ?? tailID
        }
        regions = regions.filter { $0.key.part != slot }
        stickers.removeAll { $0.part == slot }
    }

    /// Swaps every part at once, as Sorpresa does. Each slot follows the rules of ``replacePart(_:with:)``.
    /// - Parameter selection: The new parts.
    public mutating func replaceParts(with selection: PartSelection) {
        replacePart(.head, with: selection.headID)
        replacePart(.body, with: selection.bodyID)
        replacePart(.wings, with: selection.wingsID)
        replacePart(.tail, with: selection.tailID)
    }

    /// Fills a region with a paint color (Pintar).
    /// - Parameters:
    ///   - key: The region.
    ///   - colorID: The paint color's catalog ID.
    public mutating func fill(_ key: RegionKey, colorID: String) {
        regions[key, default: RegionStyle()].colorID = colorID
    }

    /// Draws a pattern over a region's fill (Patrones), in the last paint color chosen.
    /// - Parameters:
    ///   - key: The region.
    ///   - patternID: The pattern's catalog ID, or `nil` for "Sin patrón".
    ///   - colorID: The color to draw the pattern in. Ignored when `patternID` is `nil`.
    public mutating func applyPattern(_ key: RegionKey, patternID: String?, colorID: String?) {
        var style = regions[key] ?? RegionStyle()
        style.patternID = patternID
        style.patternColorID = patternID == nil ? nil : colorID
        regions[key] = style.isEmpty ? nil : style
    }

    /// Turns a shine effect on or off for a region (Brillo). Choosing a different shine replaces the current one.
    /// - Parameters:
    ///   - key: The region.
    ///   - shineID: The shine's catalog ID.
    public mutating func toggleShine(_ key: RegionKey, shineID: String) {
        var style = regions[key] ?? RegionStyle()
        style.shineID = style.shineID == shineID ? nil : shineID
        regions[key] = style.isEmpty ? nil : style
    }

    /// Places a sticker (Flores).
    /// - Parameter sticker: The sticker to add.
    /// - Throws: ``EditError/stickerLimitReached`` when there are already ``maxStickers`` stickers.
    public mutating func addSticker(_ sticker: Sticker) throws(EditError) {
        guard stickers.count < Self.maxStickers else { throw .stickerLimitReached }
        stickers.append(sticker)
    }

    /// Replaces a placed sticker with the same ``Sticker/id``, after a move, resize or rotation.
    /// Does nothing if no sticker has that ID. Scale stays within ``Sticker/scaleRange``.
    /// - Parameter sticker: The sticker's new state.
    public mutating func updateSticker(_ sticker: Sticker) {
        guard let index = stickers.firstIndex(where: { $0.id == sticker.id }) else { return }
        stickers[index] = sticker
    }

    /// Removes a placed sticker, e.g. after it was dragged onto the trash can.
    /// - Parameter id: The placed sticker's ``Sticker/id``.
    public mutating func removeSticker(id: Sticker.ID) {
        stickers.removeAll { $0.id == id }
    }

    /// Removes all paint, patterns, shine and stickers, keeping the parts (Borrar todo).
    public mutating func clearDecoration() {
        regions = [:]
        stickers = []
    }
}
