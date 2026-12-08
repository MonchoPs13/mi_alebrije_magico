/// Anything listed in `catalog.json` that the app shows by name.
///
/// Display names are never stored in the catalog: the String Catalog key is derived from the ID as
/// `catalog.<id>` (ADR 0008), so every name can be translated (PDF §11).
public protocol CatalogItem: Hashable, Sendable {
    /// Unique ID across the whole catalog. Asset files are named after it (PDF §9).
    var id: String { get }
}

extension CatalogItem {
    /// The String Catalog key of the item's display name, e.g. `"catalog.color_amarillo"`.
    public var nameKey: String {
        "catalog.\(id)"
    }

    /// The image asset of the item's thumbnail, e.g. `"thumb_body_jaguar"`.
    public var thumbnailAsset: String {
        AssetNames.thumbnail(id)
    }
}

/// A paint color (PDF §9 "Paint colors"). The paint pot art is named after the ID.
public struct PaintColor: CatalogItem {
    /// Catalog ID, e.g. `"color_rosa_mexicano"`.
    public let id: String
    /// The color as written in the catalog, e.g. `"#E6338A"`.
    public let hex: String
    /// The parsed color.
    public let rgba: RGBA

    /// Creates a paint color.
    /// - Parameters:
    ///   - id: Catalog ID.
    ///   - hex: The color as written in the catalog.
    ///   - rgba: The parsed color.
    public init(id: String, hex: String, rgba: RGBA) {
        self.id = id
        self.hex = hex
        self.rgba = rgba
    }
}

/// A pattern (Patrones, PDF §9): a seamless single-color tile named after the ID.
public struct PatternDefinition: CatalogItem, Decodable {
    /// Catalog ID, e.g. `"pattern_puntos"`. Also the tile image name.
    public let id: String
}

/// A shine effect (Brillo, PDF §9). Effects are drawn in code, so only ``builtInIDs`` are allowed.
public struct ShineDefinition: CatalogItem, Decodable {
    /// The shine effects the renderer knows how to draw: Dorado, Arcoíris and Estrellitas.
    public static let builtInIDs: Set<String> = ["gold", "rainbow", "stars"]

    /// Catalog ID: one of ``builtInIDs``.
    public let id: String
}

/// A sticker (Flores, PDF §9). The full-color art is named after the ID.
public struct StickerDefinition: CatalogItem, Decodable {
    /// Catalog ID, e.g. `"sticker_cempasuchil"`. Also the image name.
    public let id: String
}

/// A background for ¡A Jugar! (Escenario, PDF §9). The first scene in the catalog is the one Screen 7 opens on.
public struct SceneDefinition: CatalogItem, Decodable {
    /// Catalog ID, e.g. `"scene_ofrenda"`. Also the background image name.
    public let id: String
}

/// A profile avatar (PDF §9 "Avatars"). The art is named after the ID.
public struct AvatarDefinition: CatalogItem, Decodable {
    /// Catalog ID, e.g. `"avatar_calaverita"`. Also the image name.
    public let id: String
}

/// A color with red, green, blue and alpha components from 0 to 1.
public struct RGBA: Hashable, Sendable {
    /// Red, 0…1.
    public let red: Double
    /// Green, 0…1.
    public let green: Double
    /// Blue, 0…1.
    public let blue: Double
    /// Opacity, 0…1.
    public let alpha: Double

    /// Parses `#RRGGBB` or `#RRGGBBAA` (the `#` is optional, letters in either case).
    /// - Parameter hex: The color string.
    public init?(hex: String) {
        var digits = Substring(hex)
        if digits.hasPrefix("#") { digits = digits.dropFirst() }
        guard digits.count == 6 || digits.count == 8, let value = UInt32(digits, radix: 16) else { return nil }
        let full = digits.count == 6 ? (value << 8) | 0xFF : value
        red = Double((full >> 24) & 0xFF) / 255
        green = Double((full >> 16) & 0xFF) / 255
        blue = Double((full >> 8) & 0xFF) / 255
        alpha = Double(full & 0xFF) / 255
    }

    /// Creates an opaque color from a `0xRRGGBB` value.
    /// - Parameter rgb: The color, 8 bits per channel; bits above the lowest 24 are ignored.
    public init(rgb: UInt32) {
        red = Double((rgb >> 16) & 0xFF) / 255
        green = Double((rgb >> 8) & 0xFF) / 255
        blue = Double(rgb & 0xFF) / 255
        alpha = 1
    }
}
