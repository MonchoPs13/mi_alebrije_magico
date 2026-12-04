import Foundation

/// A 2D affine transform with the same meaning as `CGAffineTransform`.
///
/// A point `(x, y)` maps to `(a·x + c·y + tx, b·x + d·y + ty)`. Used for part placement on the artboard and
/// for each body pose's `decalTransform`, which carries stickers from the De pie pose into another pose (PDF §6).
///
/// Encodes as a six-element JSON array, `[a, b, c, d, tx, ty]`, exactly as the PDF §6 catalog example.
/// The app converts it with `CGAffineTransform(a:b:c:d:tx:ty:)` in one place (ADR 0006).
public struct Affine2D: Hashable, Sendable {
    /// Horizontal scale and rotation component (x → x').
    public var a: Double
    /// Rotation and shear component (x → y').
    public var b: Double
    /// Rotation and shear component (y → x').
    public var c: Double
    /// Vertical scale and rotation component (y → y').
    public var d: Double
    /// Horizontal translation.
    public var tx: Double
    /// Vertical translation.
    public var ty: Double

    /// Creates a transform from its six components.
    /// - Parameters:
    ///   - a: x → x' component.
    ///   - b: x → y' component.
    ///   - c: y → x' component.
    ///   - d: y → y' component.
    ///   - tx: Horizontal translation.
    ///   - ty: Vertical translation.
    public init(a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double) {
        self.a = a
        self.b = b
        self.c = c
        self.d = d
        self.tx = tx
        self.ty = ty
    }

    /// The transform that leaves every point unchanged.
    public static let identity = Affine2D(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)

    /// A pure translation.
    /// - Parameters:
    ///   - x: Horizontal offset.
    ///   - y: Vertical offset.
    /// - Returns: A transform that moves points by `(x, y)`.
    public static func translation(x: Double, y: Double) -> Affine2D {
        Affine2D(a: 1, b: 0, c: 0, d: 1, tx: x, ty: y)
    }

    /// A uniform scale around the origin.
    /// - Parameter factor: Scale factor; `1` leaves sizes unchanged.
    /// - Returns: A transform that scales points by `factor`.
    public static func scale(_ factor: Double) -> Affine2D {
        Affine2D(a: factor, b: 0, c: 0, d: factor, tx: 0, ty: 0)
    }

    /// A rotation around the origin.
    /// - Parameter angle: Angle in radians. Positive turns clockwise on screen, because y grows downward.
    /// - Returns: A transform that rotates points by `angle`.
    public static func rotation(_ angle: Double) -> Affine2D {
        let cosine = cos(angle)
        let sine = sin(angle)
        return Affine2D(a: cosine, b: sine, c: -sine, d: cosine, tx: 0, ty: 0)
    }

    /// A rotation around a pivot point.
    /// - Parameters:
    ///   - angle: Angle in radians.
    ///   - pivot: The point that stays fixed.
    /// - Returns: A transform that rotates points by `angle` around `pivot`.
    public static func rotation(_ angle: Double, around pivot: NormalizedPoint) -> Affine2D {
        translation(x: -pivot.x, y: -pivot.y)
            .concatenating(rotation(angle))
            .concatenating(translation(x: pivot.x, y: pivot.y))
    }

    /// Applies the transform to a point.
    /// - Parameter point: The point to transform.
    /// - Returns: The transformed point.
    public func applying(to point: NormalizedPoint) -> NormalizedPoint {
        NormalizedPoint(x: a * point.x + c * point.y + tx, y: b * point.x + d * point.y + ty)
    }

    /// Returns a transform that applies `self` first, then `other`. Same order as `CGAffineTransform.concatenating`.
    /// - Parameter other: The transform applied second.
    /// - Returns: The combined transform.
    public func concatenating(_ other: Affine2D) -> Affine2D {
        Affine2D(
            a: a * other.a + b * other.c,
            b: a * other.b + b * other.d,
            c: c * other.a + d * other.c,
            d: c * other.b + d * other.d,
            tx: tx * other.a + ty * other.c + other.tx,
            ty: tx * other.b + ty * other.d + other.ty
        )
    }

    /// The determinant of the linear part. Zero means the transform collapses the plane and can't be inverted.
    public var determinant: Double {
        a * d - b * c
    }

    /// The inverse transform, or `nil` when the transform can't be inverted.
    ///
    /// Used to turn a touch on the creature into coordinates on a part's own artboard.
    /// - Returns: A transform `t` such that `self.concatenating(t)` is the identity.
    public func inverted() -> Affine2D? {
        let det = determinant
        guard abs(det) > 1e-12, det.isFinite else { return nil }
        return Affine2D(
            a: d / det,
            b: -b / det,
            c: -c / det,
            d: a / det,
            tx: (c * ty - d * tx) / det,
            ty: (b * tx - a * ty) / det
        )
    }

    /// The rotation angle of the transform, in radians, taken from how it turns the x axis.
    public var rotation: Double {
        atan2(b, a)
    }

    /// The uniform scale factor of the transform: the square root of the absolute determinant.
    ///
    /// For transforms with different x and y scales this is their geometric mean, which is the factor used to
    /// resize a sticker when it moves into another pose.
    public var scale: Double {
        abs(determinant).squareRoot()
    }

    /// Whether every component is within `tolerance` of the matching component of `other`.
    /// - Parameters:
    ///   - other: The transform to compare with.
    ///   - tolerance: Largest allowed difference per component.
    /// - Returns: `true` when all six components are close enough.
    public func isApproximatelyEqual(to other: Affine2D, tolerance: Double = 1e-9) -> Bool {
        zip(components, other.components).allSatisfy { abs($0 - $1) <= tolerance }
    }

    private var components: [Double] { [a, b, c, d, tx, ty] }
}

extension Affine2D: Codable {
    /// Decodes from a JSON array of exactly six finite numbers, `[a, b, c, d, tx, ty]`.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError.dataCorrupted` if the array has the wrong length or a non-finite value.
    public init(from decoder: any Decoder) throws {
        var container: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
        let v = try FixedNumberArray.decode(from: &container, count: 6, typeName: "Affine2D")
        self.init(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])
    }

    /// Encodes as `[a, b, c, d, tx, ty]`.
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: Any error from `encoder`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        for value in components {
            try container.encode(value)
        }
    }
}
