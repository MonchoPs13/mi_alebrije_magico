import Foundation

/// A point in normalized artboard coordinates, where `(0, 0)` is the top-left corner and `(1, 1)` the bottom-right.
///
/// Every part is drawn on a shared 1024 × 1024 artboard (PDF §6), so anchors, attach points and sticker
/// positions are stored as fractions of that artboard. Values outside `0...1` are allowed for offsets;
/// catalog validation decides where they are not.
///
/// Encodes as a two-element JSON array, `[x, y]`, matching the catalog format in PDF §6.
/// This replaces `CGPoint` so the JSON is identical on every platform (ADR 0006).
public struct NormalizedPoint: Hashable, Sendable {
    /// Horizontal position, as a fraction of the artboard width.
    public var x: Double
    /// Vertical position, as a fraction of the artboard height. Grows downward.
    public var y: Double

    /// Creates a point.
    /// - Parameters:
    ///   - x: Horizontal position, as a fraction of the artboard width.
    ///   - y: Vertical position, as a fraction of the artboard height.
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// The artboard origin, `(0, 0)`.
    public static let zero = NormalizedPoint(x: 0, y: 0)

    /// The artboard center, `(0.5, 0.5)`.
    public static let center = NormalizedPoint(x: 0.5, y: 0.5)

    /// Whether both coordinates are within `0...1`, i.e. the point lies on the artboard.
    public var isOnArtboard: Bool {
        (0...1).contains(x) && (0...1).contains(y)
    }

    /// Adds two points component by component.
    public static func + (lhs: NormalizedPoint, rhs: NormalizedPoint) -> NormalizedPoint {
        NormalizedPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    /// Subtracts two points component by component.
    public static func - (lhs: NormalizedPoint, rhs: NormalizedPoint) -> NormalizedPoint {
        NormalizedPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }

    /// Whether this point is within `tolerance` of `other` on both axes.
    /// - Parameters:
    ///   - other: The point to compare with.
    ///   - tolerance: Largest allowed difference per axis.
    /// - Returns: `true` when both coordinates are close enough.
    public func isApproximatelyEqual(to other: NormalizedPoint, tolerance: Double = 1e-9) -> Bool {
        abs(x - other.x) <= tolerance && abs(y - other.y) <= tolerance
    }
}

extension NormalizedPoint: Codable {
    /// Decodes from a JSON array of exactly two finite numbers.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError.dataCorrupted` if the array has the wrong length or a non-finite value.
    public init(from decoder: any Decoder) throws {
        var container: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
        let values = try FixedNumberArray.decode(from: &container, count: 2, typeName: "NormalizedPoint")
        self.init(x: values[0], y: values[1])
    }

    /// Encodes as `[x, y]`.
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: Any error from `encoder`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
    }
}

/// Shared decoding for types stored as fixed-length arrays of finite numbers.
enum FixedNumberArray {
    static func decode(
        from container: inout any UnkeyedDecodingContainer,
        count: Int,
        typeName: String
    ) throws -> [Double] {
        var values: [Double] = []
        while !container.isAtEnd {
            let value = try container.decode(Double.self)
            guard value.isFinite else {
                throw DecodingError.dataCorrupted(
                    .init(codingPath: container.codingPath, debugDescription: "\(typeName) values must be finite")
                )
            }
            values.append(value)
        }
        guard values.count == count else {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: container.codingPath,
                    debugDescription: "\(typeName) needs exactly \(count) numbers, found \(values.count)"
                )
            )
        }
        return values
    }
}
