/// One part from the catalog: a head, body, wing set or tail (PDF §6, §9).
///
/// Every part is drawn on the shared 1024 × 1024 artboard. Bodies are the root: they carry one art
/// variant per pose, each with anchors where the other parts attach. Heads, wings and tails carry an
/// attach point that is placed on the body's anchor.
public struct PartDefinition: CatalogItem {
    /// Catalog ID, e.g. `"body_jaguar"`.
    public let id: String
    /// Which slot the part fills. Written as `"category"` in `catalog.json`, as in the PDF §6 example.
    public let slot: PartSlot
    /// Names of the paintable regions, 1 to 4, e.g. `["base", "belly", "legs", "spots"]`.
    public let regions: [String]
    /// Head, wings and tail only: the point placed on the body's anchor for this slot.
    public let attach: NormalizedPoint?
    /// Wings and tail only, optional: the point the part rotates around when flapping or swaying.
    public let pivot: NormalizedPoint?
    /// Bodies only: one art variant per pose.
    public let variants: [Pose: BodyVariant]?
    /// Bodies only, optional: drawing order of the four slots, back to front. See ``drawOrder``.
    public let zOrder: [PartSlot]?

    /// The order parts are drawn, back to front, when this part is the body.
    ///
    /// Defaults to wings, body, head, tail (PDF §6: wings behind; head and tail in front).
    public var drawOrder: [PartSlot] {
        zOrder ?? [.wings, .body, .head, .tail]
    }

    /// The image asset with this part's art in `pose`: the variant's asset for bodies, the ID otherwise.
    /// - Parameter pose: The pose being drawn.
    /// - Returns: The base asset name; masks, shading and line art add suffixes to it.
    public func asset(for pose: Pose) -> String {
        variants?[pose]?.asset ?? id
    }

    /// Creates a part definition.
    /// - Parameters:
    ///   - id: Catalog ID.
    ///   - slot: The slot the part fills.
    ///   - regions: Paintable region names.
    ///   - attach: Attach point, for heads, wings and tails.
    ///   - pivot: Rotation pivot, for wings and tails.
    ///   - variants: Pose variants, for bodies.
    ///   - zOrder: Drawing order override, for bodies.
    public init(
        id: String,
        slot: PartSlot,
        regions: [String],
        attach: NormalizedPoint? = nil,
        pivot: NormalizedPoint? = nil,
        variants: [Pose: BodyVariant]? = nil,
        zOrder: [PartSlot]? = nil
    ) {
        self.id = id
        self.slot = slot
        self.regions = regions
        self.attach = attach
        self.pivot = pivot
        self.variants = variants
        self.zOrder = zOrder
    }
}

extension PartDefinition: Decodable {
    private enum CodingKeys: String, CodingKey {
        case id, category, regions, attach, pivot, variants, zOrder
    }

    /// Decodes a part. Unknown keys such as `displayName` or `thumbnail` from the PDF §6 example are ignored.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when a field is missing or has the wrong type.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decode(String.self, forKey: .id),
            slot: try container.decode(PartSlot.self, forKey: .category),
            regions: try container.decode([String].self, forKey: .regions),
            attach: try container.decodeIfPresent(NormalizedPoint.self, forKey: .attach),
            pivot: try container.decodeIfPresent(NormalizedPoint.self, forKey: .pivot),
            variants: try container.decodeIfPresent([Pose: BodyVariant].self, forKey: .variants),
            zOrder: try container.decodeIfPresent([PartSlot].self, forKey: .zOrder)
        )
    }
}

/// One pose of a body (PDF §6 "Poses"). All variants share the body's region names, so paint carries over.
public struct BodyVariant: Hashable, Sendable {
    /// Base image asset for this pose, e.g. `"body_jaguar_sitting"`.
    public let asset: String
    /// Where the head, wings and tail attach on this pose's art.
    public let anchors: [PartSlot: NormalizedPoint]
    /// Maps body stickers from the De pie pose into this pose, so they stay on the torso.
    public let decalTransform: Affine2D
    /// Optional small rotation and offset per attached part in this pose.
    public let attachments: [PartSlot: AttachmentAdjust]

    /// Creates a body variant.
    /// - Parameters:
    ///   - asset: Base image asset.
    ///   - anchors: Attach locations for head, wings and tail.
    ///   - decalTransform: Sticker mapping from De pie.
    ///   - attachments: Per-part adjustments.
    public init(
        asset: String,
        anchors: [PartSlot: NormalizedPoint],
        decalTransform: Affine2D = .identity,
        attachments: [PartSlot: AttachmentAdjust] = [:]
    ) {
        self.asset = asset
        self.anchors = anchors
        self.decalTransform = decalTransform
        self.attachments = attachments
    }
}

extension BodyVariant: Decodable {
    private enum CodingKeys: String, CodingKey {
        case asset, anchors, decalTransform, attachments
    }

    /// Decodes a variant. A missing `decalTransform` means identity; missing `attachments` means none.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when a field is missing or has the wrong type.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            asset: try container.decode(String.self, forKey: .asset),
            anchors: try container.decode([PartSlot: NormalizedPoint].self, forKey: .anchors),
            decalTransform: try container.decodeIfPresent(Affine2D.self, forKey: .decalTransform) ?? .identity,
            attachments: try container.decodeIfPresent([PartSlot: AttachmentAdjust].self, forKey: .attachments) ?? [:]
        )
    }
}

/// A small per-pose tweak to an attached part (PDF §6: "each variant can give each attached part a small
/// rotation and offset").
public struct AttachmentAdjust: Hashable, Sendable {
    /// Rotation around the part's attach point, in radians.
    public let rotation: Double
    /// Extra offset after attaching, in normalized artboard units.
    public let offset: NormalizedPoint

    /// Creates an adjustment.
    /// - Parameters:
    ///   - rotation: Rotation around the attach point, in radians.
    ///   - offset: Extra offset in normalized units.
    public init(rotation: Double = 0, offset: NormalizedPoint = .zero) {
        self.rotation = rotation
        self.offset = offset
    }
}

extension AttachmentAdjust: Decodable {
    private enum CodingKeys: String, CodingKey {
        case rotation, offset
    }

    /// Decodes an adjustment; both fields are optional.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when a field has the wrong type.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            rotation: try container.decodeIfPresent(Double.self, forKey: .rotation) ?? 0,
            offset: try container.decodeIfPresent(NormalizedPoint.self, forKey: .offset) ?? .zero
        )
    }
}
