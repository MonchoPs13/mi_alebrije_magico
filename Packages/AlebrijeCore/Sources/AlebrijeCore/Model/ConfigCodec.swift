import Foundation

/// Reads and writes ``AlebrijeConfig`` as JSON: the only way a design should be persisted.
///
/// - Encoding always writes the current schema version with sorted keys, so equal designs give identical bytes.
/// - Decoding accepts any older schema version it knows how to migrate, one version at a time, and returns a
///   config at ``AlebrijeConfig/currentSchemaVersion``.
///
/// To change the JSON shape: bump ``AlebrijeConfig/currentSchemaVersion``, add a step to
/// `ConfigMigration.all` that turns the previous version into the new one, and add a fixture test.
/// See `docs/guides/change-the-data-model.md`.
public enum ConfigCodec {
    /// Encodes a design at the current schema version.
    /// - Parameter config: The design to encode.
    /// - Returns: Compact JSON with sorted keys.
    /// - Throws: `EncodingError` if a number can't be represented in JSON (for example `NaN`).
    public static func encode(_ config: AlebrijeConfig) throws -> Data {
        var current = config
        current.schemaVersion = AlebrijeConfig.currentSchemaVersion
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(current)
    }

    /// Decodes a design of any supported schema version, migrating it to the current one.
    /// - Parameter data: JSON produced by ``encode(_:)`` in this or an earlier version of the app.
    /// - Returns: The design at the current schema version.
    /// - Throws: ``ConfigCodecError/unsupportedFutureVersion(_:)`` for data written by a newer app,
    ///   ``ConfigCodecError/corrupt`` for anything else that can't be read.
    public static func decode(_ data: Data) throws(ConfigCodecError) -> AlebrijeConfig {
        try decode(data, migrations: ConfigMigration.all)
    }

    /// Decodes with an explicit list of migrations. Internal so tests can exercise the migration mechanism.
    static func decode(_ data: Data, migrations: [ConfigMigration]) throws(ConfigCodecError) -> AlebrijeConfig {
        let target = AlebrijeConfig.currentSchemaVersion
        guard var json = try? JSONDecoder().decode(JSONValue.self, from: data),
            case .number(let rawVersion)? = json["schemaVersion"],
            let version = Int(exactly: rawVersion), version >= 0
        else { throw .corrupt }
        guard version <= target else { throw .unsupportedFutureVersion(version) }

        for from in version..<target {
            guard let step = migrations.first(where: { $0.fromVersion == from }) else { throw .corrupt }
            do {
                json = try step.migrate(json)
            } catch {
                throw .corrupt
            }
            json["schemaVersion"] = .number(Double(from + 1))
        }

        guard let migrated = try? JSONEncoder().encode(json),
            let config = try? JSONDecoder().decode(AlebrijeConfig.self, from: migrated)
        else { throw .corrupt }
        return config
    }
}

/// Why a saved design couldn't be read. The app never crashes on these (PDF §7); `persistence` decides
/// what to show instead.
public enum ConfigCodecError: Error, Equatable, Sendable {
    /// The data isn't a valid design of any known version.
    case corrupt
    /// The data was written by a newer version of the app, with this schema version.
    case unsupportedFutureVersion(Int)
}

/// One step that turns a design JSON of `fromVersion` into `fromVersion + 1`.
///
/// The codec updates `schemaVersion` after each step, so a step only changes the fields that moved.
struct ConfigMigration: Sendable {
    let fromVersion: Int
    let migrate: @Sendable (JSONValue) throws -> JSONValue

    /// Every migration shipped in the app, in any order. Version 1 is the first schema, so there are none yet.
    static let all: [ConfigMigration] = []
}

/// A JSON document as a Swift value, so migrations can reshape old data without `Any`.
enum JSONValue: Codable, Hashable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }

    /// Reads or writes a field of an object. Reading from a non-object gives `nil`; writing to one does nothing.
    subscript(key: String) -> JSONValue? {
        get {
            guard case .object(let fields) = self else { return nil }
            return fields[key]
        }
        set {
            guard case .object(var fields) = self else { return }
            fields[key] = newValue
            self = .object(fields)
        }
    }
}
