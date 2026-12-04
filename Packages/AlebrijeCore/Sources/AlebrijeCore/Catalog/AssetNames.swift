/// How image assets are named, derived from catalog IDs (PDF §9: "files named exactly as the catalog IDs").
///
/// This is the single source of truth for asset names: the renderer uses these functions to load art, and
/// ``Catalog/requiredAssetNames()`` uses them to list every file a catalog needs.
public enum AssetNames {
    /// The line art (black chibi outline), always drawn on top. E.g. `"body_jaguar_standing_line"`.
    /// - Parameter asset: A part's base asset name for one pose (see ``PartDefinition/asset(for:)``).
    /// - Returns: The image name.
    public static func lineArt(_ asset: String) -> String {
        "\(asset)_line"
    }

    /// The shading layer (multiply, about 20% opacity). E.g. `"head_xolo_shading"`.
    /// - Parameter asset: A part's base asset name for one pose.
    /// - Returns: The image name.
    public static func shading(_ asset: String) -> String {
        "\(asset)_shading"
    }

    /// The alpha mask of one paintable region. E.g. `"body_jaguar_sitting_belly"`.
    /// - Parameters:
    ///   - asset: A part's base asset name for one pose.
    ///   - region: A region name from the part's catalog entry.
    /// - Returns: The image name.
    public static func mask(_ asset: String, region: String) -> String {
        "\(asset)_\(region)"
    }

    /// The thumbnail of a catalog item. E.g. `"thumb_body_jaguar"`.
    /// - Parameter id: A catalog ID.
    /// - Returns: The image name.
    public static func thumbnail(_ id: String) -> String {
        "thumb_\(id)"
    }
}

extension Catalog {
    /// Every image the catalog refers to, so missing art can be caught before the app runs.
    ///
    /// | Content | Images |
    /// |---|---|
    /// | Each part, for each of its assets (one per pose for bodies, one otherwise) | line art, shading, one mask per region |
    /// | Each part | thumbnail |
    /// | Colors, patterns, stickers, avatars | an image named after the ID |
    /// | Scenes | the background, named after the ID, and a thumbnail for the panel |
    /// | Shines | a thumbnail for the tray (the effect itself is drawn in code) |
    /// - Returns: The image names.
    public func requiredAssetNames() -> Set<String> {
        var names = Set<String>()
        for part in parts {
            let assets = part.slot == .body ? Pose.allCases.map { part.asset(for: $0) } : [part.id]
            for asset in assets {
                names.insert(AssetNames.lineArt(asset))
                names.insert(AssetNames.shading(asset))
                for region in part.regions {
                    names.insert(AssetNames.mask(asset, region: region))
                }
            }
            names.insert(AssetNames.thumbnail(part.id))
        }
        names.formUnion(colors.map(\.id))
        names.formUnion(patterns.map(\.id))
        names.formUnion(stickers.map(\.id))
        names.formUnion(avatars.map(\.id))
        names.formUnion(scenes.map(\.id))
        names.formUnion(scenes.map { AssetNames.thumbnail($0.id) })
        names.formUnion(shines.map { AssetNames.thumbnail($0.id) })
        return names
    }
}
