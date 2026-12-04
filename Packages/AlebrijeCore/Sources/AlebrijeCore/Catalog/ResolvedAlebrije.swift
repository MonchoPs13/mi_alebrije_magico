/// A design checked against the catalog: every ID in ``config`` exists, and the parts are at hand.
///
/// Rendering and editing work from this, never from a raw ``AlebrijeConfig``, so they don't need to handle
/// missing content. Create it with ``Catalog/resolve(_:)``.
public struct ResolvedAlebrije: Hashable, Sendable {
    /// The cleaned design: unknown IDs replaced or removed (see ``Catalog/resolve(_:)``).
    public let config: AlebrijeConfig
    /// The head.
    public let head: PartDefinition
    /// The body. Always has all three pose variants.
    public let body: PartDefinition
    /// The wings, or `nil` for "Sin alas".
    public let wings: PartDefinition?
    /// The tail.
    public let tail: PartDefinition
    /// Whether anything had to be replaced or removed. When `true`, the app may save ``config`` back.
    public let wasRepaired: Bool

    /// The part in `slot`, or `nil` for empty wings.
    /// - Parameter slot: The slot.
    /// - Returns: The part definition.
    public func part(for slot: PartSlot) -> PartDefinition? {
        switch slot {
        case .head: head
        case .body: body
        case .wings: wings
        case .tail: tail
        }
    }

    /// The parts that are present, in the body's drawing order, back to front.
    public var partsInDrawOrder: [PartDefinition] {
        body.drawOrder.compactMap { part(for: $0) }
    }
}

extension Catalog {
    /// Checks a saved design against this catalog and repairs anything that no longer exists.
    ///
    /// Never fails (PDF §7: "the app never crashes over this"). Rules, in order:
    /// - A head, body or tail ID that's unknown or belongs to another slot becomes the default part.
    /// - A wings ID that's unknown or belongs to another slot becomes the default wings; `nil` stays "Sin alas".
    /// - Region styles for a missing part or a region the part doesn't have are dropped.
    /// - Unknown color IDs become white (`nil`); unknown patterns and shines are dropped. A dropped pattern
    ///   also drops its pattern color. Styles left empty are removed.
    /// - Stickers with an unknown sticker ID, or on wings that aren't there, are dropped; only the first
    ///   ``AlebrijeConfig/maxStickers`` are kept.
    /// - Parameter config: A design, usually just decoded.
    /// - Returns: The repaired design with its parts.
    public func resolve(_ config: AlebrijeConfig) -> ResolvedAlebrije {
        func resolvePart(_ id: String?, _ slot: PartSlot) -> PartDefinition {
            if let id, let part = part(id), part.slot == slot { return part }
            return defaultPart(for: slot)
        }

        let head = resolvePart(config.headID, .head)
        let body = resolvePart(config.bodyID, .body)
        let tail = resolvePart(config.tailID, .tail)
        let wings = config.wingsID.map { resolvePart($0, .wings) }
        let parts: [PartSlot: PartDefinition] = [.head: head, .body: body, .tail: tail].merging(
            wings.map { [.wings: $0] } ?? [:],
            uniquingKeysWith: { first, _ in first }
        )

        var regions: [RegionKey: RegionStyle] = [:]
        for (key, style) in config.regions {
            guard let part = parts[key.part], part.regions.contains(key.region) else { continue }
            var cleaned = style
            if let id = cleaned.colorID, color(id) == nil { cleaned.colorID = nil }
            if let id = cleaned.patternID, !hasPattern(id) { cleaned.patternID = nil }
            if cleaned.patternID == nil { cleaned.patternColorID = nil }
            if let id = cleaned.patternColorID, color(id) == nil { cleaned.patternColorID = nil }
            if let id = cleaned.shineID, !hasShine(id) { cleaned.shineID = nil }
            if !cleaned.isEmpty {
                regions[key] = cleaned
            }
        }

        let stickers = Array(
            config.stickers
                .filter { hasSticker($0.stickerID) && parts[$0.part] != nil }
                .prefix(AlebrijeConfig.maxStickers)
        )

        let cleaned = AlebrijeConfig(
            headID: head.id,
            bodyID: body.id,
            wingsID: wings?.id,
            tailID: tail.id,
            regions: regions,
            stickers: stickers
        )
        var original = config
        original.schemaVersion = AlebrijeConfig.currentSchemaVersion
        return ResolvedAlebrije(
            config: cleaned,
            head: head,
            body: body,
            wings: wings,
            tail: tail,
            wasRepaired: cleaned != original
        )
    }
}
