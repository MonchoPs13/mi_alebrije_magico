import Foundation

/// A small grid of alpha values covering one artboard, used to tell which painted region is under a finger
/// (PDF §6 "On tap", §8: "Hit-testing reads a small 256 × 256 bitmap").
///
/// Row 0 is the top of the artboard, like ``NormalizedPoint`` (y grows downward). The app builds masks from the
/// art (`MaskCache`); tests build them from shapes.
///
/// ```swift
/// let mask = AlphaMask(width: 2, height: 1, alphas: [0, 255])!
/// mask.alpha(at: NormalizedPoint(x: 0.75, y: 0.5))  // 1.0
/// ```
public struct AlphaMask: Hashable, Sendable {
    /// The size the app uses for every mask (PDF §8).
    public static let standardSize = 256

    /// Columns.
    public let width: Int
    /// Rows.
    public let height: Int
    /// `width × height` values, row by row from the top; 0 is transparent, 255 opaque.
    public let alphas: [UInt8]

    /// Creates a mask, or `nil` when the sizes don't match, so a badly read image can't produce a misleading mask.
    /// - Parameters:
    ///   - width: Columns, at least 1.
    ///   - height: Rows, at least 1.
    ///   - alphas: Exactly `width × height` values, row by row from the top.
    public init?(width: Int, height: Int, alphas: [UInt8]) {
        guard width > 0, height > 0, alphas.count == width * height else { return nil }
        self.width = width
        self.height = height
        self.alphas = alphas
    }

    /// The alpha at a point of the artboard, from the nearest pixel.
    /// - Parameter point: A point in 0…1 on both axes. The right and bottom edges (exactly 1) read the last pixel.
    /// - Returns: 0…1; 0 outside the artboard.
    public func alpha(at point: NormalizedPoint) -> Double {
        guard let (column, row) = pixel(containing: point) else { return 0 }
        return alpha(column: column, row: row)
    }

    /// The alpha of one pixel.
    /// - Parameters:
    ///   - column: 0 ..< `width`.
    ///   - row: 0 ..< `height`.
    /// - Returns: 0…1; 0 outside the grid.
    public func alpha(column: Int, row: Int) -> Double {
        guard (0..<width).contains(column), (0..<height).contains(row) else { return 0 }
        return Double(alphas[row * width + column]) / 255
    }

    /// The pixel a point falls in.
    /// - Parameter point: A point in 0…1 on both axes.
    /// - Returns: Its column and row, or `nil` outside the artboard (or for a non-finite point).
    public func pixel(containing point: NormalizedPoint) -> (column: Int, row: Int)? {
        guard point.isOnArtboard else { return nil }
        let column = min(Int((point.x * Double(width)).rounded(.down)), width - 1)
        let row = min(Int((point.y * Double(height)).rounded(.down)), height - 1)
        return (column, row)
    }
}
