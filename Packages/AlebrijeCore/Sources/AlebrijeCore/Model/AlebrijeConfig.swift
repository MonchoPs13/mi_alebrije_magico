import Foundation

/// The complete design of one alebrije: which parts it has and how they are decorated.
///
/// An alebrije is never stored as a picture, only as this small recipe (PDF §6). The same config draws the
/// creature everywhere: builder, decorator, Ofrenda, ¡A Jugar!, thumbnails and photos. Parts, colors,
/// patterns and stickers are referenced by catalog ID, never by raw value (PDF §7), so the art team can
/// change them without breaking saved alebrijes.
///
/// Persist it with ``ConfigCodec``, never with a `JSONEncoder` directly.
public struct AlebrijeConfig: Codable, Hashable, Sendable {
    /// The schema version written by this build. Bump it and add a migration when the JSON shape changes.
    public static let currentSchemaVersion = 1

    /// Most stickers an alebrije can carry (PDF §5 Screen 5).
    public static let maxStickers = 30

    /// Version of the JSON shape this value was decoded from. Always ``currentSchemaVersion`` after decoding.
    public var schemaVersion: Int
    /// Catalog ID of the head.
    public var headID: String
    /// Catalog ID of the body.
    public var bodyID: String
    /// Catalog ID of the wings, or `nil` for "Sin alas".
    public var wingsID: String?
    /// Catalog ID of the tail.
    public var tailID: String
    /// Decoration of each painted region. Regions without an entry are plain white.
    public var regions: [RegionKey: RegionStyle]
    /// Stickers (Flores), in the order they were placed. At most ``maxStickers``.
    public var stickers: [Sticker]

    /// Creates a design at the current schema version.
    /// - Parameters:
    ///   - headID: Catalog ID of the head.
    ///   - bodyID: Catalog ID of the body.
    ///   - wingsID: Catalog ID of the wings, or `nil` for "Sin alas".
    ///   - tailID: Catalog ID of the tail.
    ///   - regions: Decoration per region.
    ///   - stickers: Placed stickers.
    public init(
        headID: String,
        bodyID: String,
        wingsID: String?,
        tailID: String,
        regions: [RegionKey: RegionStyle] = [:],
        stickers: [Sticker] = []
    ) {
        self.schemaVersion = Self.currentSchemaVersion
        self.headID = headID
        self.bodyID = bodyID
        self.wingsID = wingsID
        self.tailID = tailID
        self.regions = regions
        self.stickers = stickers
    }

    /// Whether the alebrije has wings. Volar is only available with wings (PDF §5 Screen 7).
    public var hasWings: Bool {
        wingsID != nil
    }

    /// Whether anything has been painted, patterned, made shiny or stickered.
    ///
    /// Screen 5 uses this to show the "¡Dale color a tu alebrije!" hint before moving on.
    public var isDecorated: Bool {
        !stickers.isEmpty || regions.values.contains { !$0.isEmpty }
    }

    /// The catalog ID of the part in `slot`, or `nil` when the slot is empty ("Sin alas").
    /// - Parameter slot: The slot to read.
    /// - Returns: The part's catalog ID.
    public func partID(for slot: PartSlot) -> String? {
        switch slot {
        case .head: headID
        case .body: bodyID
        case .wings: wingsID
        case .tail: tailID
        }
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, headID, bodyID, wingsID, tailID, regions, stickers
    }

    /// Decodes a design. Missing `regions` and `stickers` decode as empty.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when a required field is missing or malformed.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        headID = try container.decode(String.self, forKey: .headID)
        bodyID = try container.decode(String.self, forKey: .bodyID)
        wingsID = try container.decodeIfPresent(String.self, forKey: .wingsID)
        tailID = try container.decode(String.self, forKey: .tailID)
        regions = try container.decodeIfPresent([RegionKey: RegionStyle].self, forKey: .regions) ?? [:]
        stickers = try container.decodeIfPresent([Sticker].self, forKey: .stickers) ?? []
    }
}

/// Identifies one paintable region of one part, for example the belly of the body.
///
/// Encodes as the string `"<slot>.<region>"`, e.g. `"body.belly"`, both on its own and as a dictionary key,
/// so saved designs read naturally: `"regions": {"body.belly": {...}}`.
public struct RegionKey: Hashable, Sendable {
    /// The part the region belongs to.
    public var part: PartSlot
    /// The region name as listed in the part's catalog entry, e.g. `"belly"`. Must not contain a dot.
    public var region: String

    /// Creates a region key.
    /// - Parameters:
    ///   - part: The part the region belongs to.
    ///   - region: The region name from the catalog.
    public init(part: PartSlot, region: String) {
        self.part = part
        self.region = region
    }

    /// The encoded form, `"<slot>.<region>"`.
    public var stringValue: String {
        "\(part.rawValue).\(region)"
    }

    /// Parses `"<slot>.<region>"`.
    /// - Parameter stringValue: The encoded form.
    public init?(stringValue: String) {
        guard let dot = stringValue.firstIndex(of: ".") else { return nil }
        let region = String(stringValue[stringValue.index(after: dot)...])
        guard let part = PartSlot(rawValue: String(stringValue[..<dot])), !region.isEmpty else { return nil }
        self.init(part: part, region: region)
    }
}

extension RegionKey: Codable {
    /// Decodes from a `"<slot>.<region>"` string.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError.dataCorrupted` when the string isn't a valid key.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        guard let key = RegionKey(stringValue: string) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid region key '\(string)'")
        }
        self = key
    }

    /// Encodes as a `"<slot>.<region>"` string.
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: Any error from `encoder`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(stringValue)
    }
}

extension RegionKey: CodingKeyRepresentable {
    private struct Key: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    /// The dictionary key used when a `[RegionKey: …]` dictionary is encoded.
    public var codingKey: any CodingKey {
        Key(stringValue: stringValue)
    }

    /// Reads a region key back from a dictionary key.
    /// - Parameter codingKey: The dictionary key.
    public init?<T: CodingKey>(codingKey: T) {
        self.init(stringValue: codingKey.stringValue)
    }
}

/// How one region is decorated (PDF §6 "Draw order for one part": fill, then pattern, then shine).
///
/// Every field is a catalog ID. `nil` fields are omitted from the JSON.
public struct RegionStyle: Codable, Hashable, Sendable {
    /// Paint color ID, or `nil` for white.
    public var colorID: String?
    /// Pattern ID, or `nil` for "Sin patrón".
    public var patternID: String?
    /// Color ID the pattern is drawn in: the last paint color chosen when the pattern was applied.
    public var patternColorID: String?
    /// Shine effect ID (`"gold"`, `"rainbow"` or `"stars"`), or `nil` for none.
    public var shineID: String?

    /// Creates a region style.
    /// - Parameters:
    ///   - colorID: Paint color ID, or `nil` for white.
    ///   - patternID: Pattern ID, or `nil` for none.
    ///   - patternColorID: Color ID for the pattern.
    ///   - shineID: Shine effect ID, or `nil` for none.
    public init(colorID: String? = nil, patternID: String? = nil, patternColorID: String? = nil, shineID: String? = nil)
    {
        self.colorID = colorID
        self.patternID = patternID
        self.patternColorID = patternColorID
        self.shineID = shineID
    }

    /// Whether the region has no decoration at all, i.e. looks plain white.
    public var isEmpty: Bool {
        colorID == nil && patternID == nil && shineID == nil
    }
}

/// A sticker (Flores) placed on the alebrije (PDF §5 Screen 5 "Stickers").
///
/// A sticker belongs to the part under its center point and moves with that part in every pose.
/// Its position is stored in that part's artboard in the De pie pose; other poses map it with the body
/// variant's `decalTransform` (PDF §6).
public struct Sticker: Codable, Hashable, Identifiable, Sendable {
    /// Smallest and largest allowed scale (PDF §5 Screen 5: pinch from 0.5× to 2×).
    public static let scaleRange: ClosedRange<Double> = 0.5...2.0
    /// Width and height of a sticker at scale 1, as a fraction of its part's artboard. The PDF sets none; this
    /// keeps a sticker between 0.08 and 0.32 of the artboard across ``scaleRange`` (SPEC-rendering §2.2).
    public static let baseSize = 0.16

    /// Identity of this placed sticker, so two copies of the same flower can be told apart.
    public var id: UUID
    /// Catalog ID of the sticker art.
    public var stickerID: String
    /// The part the sticker is attached to.
    public var part: PartSlot
    /// Center of the sticker on the part's artboard, in the De pie pose.
    public var position: NormalizedPoint
    /// Size multiplier, always within ``scaleRange``. Out-of-range values are clamped.
    public var scale: Double {
        didSet { scale = Self.clampScale(scale) }
    }
    /// Rotation in radians. Positive turns clockwise on screen.
    public var rotation: Double

    /// Creates a sticker. `scale` is clamped to ``scaleRange``.
    /// - Parameters:
    ///   - id: Identity of this placed sticker.
    ///   - stickerID: Catalog ID of the sticker art.
    ///   - part: The part the sticker is attached to.
    ///   - position: Center on the part's artboard, De pie pose.
    ///   - scale: Size multiplier.
    ///   - rotation: Rotation in radians.
    public init(
        id: UUID = UUID(),
        stickerID: String,
        part: PartSlot,
        position: NormalizedPoint,
        scale: Double = 1,
        rotation: Double = 0
    ) {
        self.id = id
        self.stickerID = stickerID
        self.part = part
        self.position = position
        self.scale = Self.clampScale(scale)
        self.rotation = rotation
    }

    private enum CodingKeys: String, CodingKey {
        case id, stickerID, part, position, scale, rotation
    }

    /// Decodes a sticker, clamping `scale` to ``scaleRange``.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when a field is missing or malformed, or a number isn't finite.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let scale = try container.decode(Double.self, forKey: .scale)
        let rotation = try container.decode(Double.self, forKey: .rotation)
        guard scale.isFinite, rotation.isFinite else {
            throw DecodingError.dataCorruptedError(
                forKey: .scale,
                in: container,
                debugDescription: "Sticker scale and rotation must be finite"
            )
        }
        self.init(
            id: try container.decode(UUID.self, forKey: .id),
            stickerID: try container.decode(String.self, forKey: .stickerID),
            part: try container.decode(PartSlot.self, forKey: .part),
            position: try container.decode(NormalizedPoint.self, forKey: .position),
            scale: scale,
            rotation: rotation
        )
    }

    private static func clampScale(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        return min(max(value, scaleRange.lowerBound), scaleRange.upperBound)
    }
}
