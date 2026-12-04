import Foundation

/// The raw shape of `catalog.json`, before validation. See `docs/architecture/catalog.md` for every field.
struct CatalogFile: Decodable, Sendable {
    struct ColorEntry: Decodable, Sendable {
        let id: String
        let hex: String
    }

    let schemaVersion: Int
    let defaults: [PartSlot: String]
    let parts: [PartDefinition]
    let colors: [ColorEntry]
    let patterns: [PatternDefinition]
    let shines: [ShineDefinition]
    let stickers: [StickerDefinition]
    let scenes: [SceneDefinition]
    let avatars: [AvatarDefinition]
    let facts: [String]
    let randomNames: [String]

    /// Decodes the raw shape, turning `DecodingError` into ``CatalogError/malformed(path:reason:)``.
    static func decode(_ data: Data) throws(CatalogError) -> CatalogFile {
        do {
            return try JSONDecoder().decode(CatalogFile.self, from: data)
        } catch let error as DecodingError {
            throw Self.describe(error)
        } catch {
            throw .malformed(path: "", reason: "\(error)")
        }
    }

    private static func describe(_ error: DecodingError) -> CatalogError {
        switch error {
        case .keyNotFound(let key, let context):
            return .malformed(path: path(context.codingPath + [key]), reason: "missing key '\(key.stringValue)'")
        case .typeMismatch(let type, let context):
            return .malformed(path: path(context.codingPath), reason: "expected \(type)")
        case .valueNotFound(let type, let context):
            return .malformed(path: path(context.codingPath), reason: "expected \(type), found null")
        case .dataCorrupted(let context):
            return .malformed(path: path(context.codingPath), reason: context.debugDescription)
        @unknown default:
            return .malformed(path: "", reason: "\(error)")
        }
    }

    private static func path(_ keys: [any CodingKey]) -> String {
        var result = ""
        for key in keys {
            if let index = key.intValue {
                result += "[\(index)]"
            } else {
                result += result.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
        return result.isEmpty ? "(root)" : result
    }
}
