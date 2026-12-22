import AlebrijeCore
import CoreGraphics

// The one place where the core's artboard geometry (fractions of the artboard, y down; ADR 0006) becomes
// CoreGraphics geometry in points. A view that draws the artboard in a square of `side` points scales every
// position by `side`. No other file should do this math.

extension Affine2D {
    /// The same transform for an artboard drawn `side` points wide.
    ///
    /// CoreGraphics uses the same formula as the core (x' = a·x + c·y + tx, y' = b·x + d·y + ty), so only the
    /// translation scales: for p in points, side · (M · p / side + t) = M · p + side · t.
    /// - Parameter side: The artboard's size in points.
    /// - Returns: The transform in points.
    func cgAffineTransform(side: CGFloat) -> CGAffineTransform {
        CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx * side, ty: ty * side)
    }
}

extension NormalizedPoint {
    /// A point of an artboard drawn `side` points wide.
    /// - Parameters:
    ///   - point: The point in the view's coordinates (top-left origin).
    ///   - side: The artboard's size in points.
    init(_ point: CGPoint, side: CGFloat) {
        self.init(x: point.x / side, y: point.y / side)
    }

    /// The point in a view that draws the artboard `side` points wide.
    /// - Parameter side: The artboard's size in points.
    /// - Returns: The point, top-left origin.
    func cgPoint(side: CGFloat) -> CGPoint {
        CGPoint(x: x * side, y: y * side)
    }
}
