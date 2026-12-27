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

    /// The smallest box holding every pixel whose alpha is above `threshold`, as fractions of the artboard
    /// (y down). Screen 4's carousel uses it to zoom a part, which sits somewhere on the shared artboard, so it
    /// fills its card.
    /// - Parameter threshold: Alpha (0…1) a pixel must be above to count. Low by default, so faint
    ///   anti-aliased edges still count.
    /// - Returns: The box, or `nil` when no pixel is above the threshold.
    public func visibleBounds(threshold: Double = 0.1) -> MaskBounds? {
        let cutoff = UInt8(max(0, min(255, (threshold * 255).rounded(.down))))
        var minColumn = width
        var maxColumn = -1
        var minRow = height
        var maxRow = -1
        for row in 0..<height {
            for column in 0..<width where alphas[row * width + column] > cutoff {
                minColumn = min(minColumn, column)
                maxColumn = max(maxColumn, column)
                minRow = min(minRow, row)
                maxRow = max(maxRow, row)
            }
        }
        guard maxColumn >= 0 else { return nil }
        return MaskBounds(
            minX: Double(minColumn) / Double(width), minY: Double(minRow) / Double(height),
            maxX: Double(maxColumn + 1) / Double(width), maxY: Double(maxRow + 1) / Double(height))
    }
}

/// A box on the artboard, as fractions from 0 to 1 (y down), such as the part of a mask that has something drawn.
public struct MaskBounds: Hashable, Sendable {
    /// Left edge.
    public let minX: Double
    /// Top edge.
    public let minY: Double
    /// Right edge.
    public let maxX: Double
    /// Bottom edge.
    public let maxY: Double

    /// Creates a box.
    /// - Parameters:
    ///   - minX: Left edge.
    ///   - minY: Top edge.
    ///   - maxX: Right edge.
    ///   - maxY: Bottom edge.
    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    /// Width.
    public var width: Double { maxX - minX }
    /// Height.
    public var height: Double { maxY - minY }
    /// Horizontal center.
    public var midX: Double { (minX + maxX) / 2 }
    /// Vertical center.
    public var midY: Double { (minY + maxY) / 2 }

    /// How much to enlarge the artboard so this box fills `fill` of a square of the same size, at most
    /// `maximum` times.
    /// - Parameters:
    ///   - fill: The share of the square the box's longer side should take, such as 0.85.
    ///   - maximum: The largest zoom, so a tiny part isn't blown up.
    /// - Returns: The zoom, at least 1.
    public func zoom(toFill fill: Double, maximum: Double) -> Double {
        let longest = max(width, height)
        guard longest > 0 else { return 1 }
        return max(1, min(maximum, fill / longest))
    }
}
