import Foundation
import Testing

@testable import AlebrijeCore

@Suite("AlphaMask")
struct AlphaMaskTests {
    // 3 × 2, row by row from the top.
    let mask = AlphaMask(width: 3, height: 2, alphas: [0, 51, 102, 153, 204, 255])!

    @Test("Refuses sizes that don't match the bytes")
    func refusesBadSizes() {
        #expect(AlphaMask(width: 2, height: 2, alphas: [0, 0, 0]) == nil)
        #expect(AlphaMask(width: 0, height: 0, alphas: []) == nil)
        #expect(AlphaMask(width: -1, height: -1, alphas: [0]) == nil)
        #expect(AlphaMask(width: 1, height: 1, alphas: [7]) != nil)
    }

    @Test("Corners and edges read the nearest pixel, y down")
    func corners() {
        #expect(mask.alpha(at: NormalizedPoint(x: 0, y: 0)) == 0)
        #expect(mask.alpha(at: NormalizedPoint(x: 1, y: 0)) == 0.4, "the right edge reads the last column")
        #expect(mask.alpha(at: NormalizedPoint(x: 0, y: 1)) == 0.6, "the bottom edge reads the last row")
        #expect(mask.alpha(at: NormalizedPoint(x: 1, y: 1)) == 1)
    }

    @Test("A point picks the pixel it falls in")
    func rounding() {
        // Column boundaries at 1/3 and 2/3, row boundary at 1/2.
        #expect(mask.alpha(at: NormalizedPoint(x: 0.33, y: 0.49)) == 0)
        #expect(mask.alpha(at: NormalizedPoint(x: 0.34, y: 0.49)) == 0.2)
        #expect(mask.alpha(at: NormalizedPoint(x: 0.34, y: 0.5)) == 0.8)
        let pixel = mask.pixel(containing: NormalizedPoint(x: 0.7, y: 0.2))
        #expect(pixel?.column == 2)
        #expect(pixel?.row == 0)
    }

    @Test(
        "Outside the artboard reads 0",
        arguments: [
            NormalizedPoint(x: -0.01, y: 0.5), NormalizedPoint(x: 1.01, y: 0.5),
            NormalizedPoint(x: 0.5, y: -0.2), NormalizedPoint(x: 0.5, y: 3),
            NormalizedPoint(x: .nan, y: 0.5), NormalizedPoint(x: .infinity, y: 0.5),
        ])
    func outside(point: NormalizedPoint) {
        #expect(mask.alpha(at: point) == 0)
        #expect(mask.pixel(containing: point)?.column == nil)
    }

    @Test("Pixels outside the grid read 0")
    func pixelsOutsideGrid() {
        #expect(mask.alpha(column: 2, row: 1) == 1)
        #expect(mask.alpha(column: 3, row: 0) == 0)
        #expect(mask.alpha(column: 0, row: -1) == 0)
    }

    @Test("The app's masks are 256 × 256 (PDF §8)")
    func standardSize() {
        #expect(AlphaMask.standardSize == 256)
    }

    @Test("Visible bounds hold every pixel above the threshold, as fractions, y down")
    func boundsOfDrawnPixels() throws {
        // 4 × 4, with something drawn in columns 1–2 of rows 2–3, and a faint pixel at the top left.
        var alphas = [UInt8](repeating: 0, count: 16)
        alphas[0] = 10
        for row in 2...3 {
            for column in 1...2 { alphas[row * 4 + column] = 255 }
        }
        let mask = try #require(AlphaMask(width: 4, height: 4, alphas: alphas))
        let bounds = try #require(mask.visibleBounds())
        #expect(bounds == MaskBounds(minX: 0.25, minY: 0.5, maxX: 0.75, maxY: 1))
        #expect(bounds.width == 0.5 && bounds.height == 0.5)
        #expect(bounds.midX == 0.5 && bounds.midY == 0.75)
        #expect(mask.visibleBounds(threshold: 0.01) == MaskBounds(minX: 0, minY: 0, maxX: 0.75, maxY: 1))
    }

    @Test("An empty mask has no visible bounds")
    func noBoundsWhenEmpty() throws {
        let mask = try #require(AlphaMask(width: 2, height: 2, alphas: [0, 0, 0, 0]))
        #expect(mask.visibleBounds() == nil)
    }

    @Test("Zoom fills the square with the longer side, within limits")
    func zoomToFill() {
        #expect(MaskBounds(minX: 0.25, minY: 0.25, maxX: 0.75, maxY: 0.5).zoom(toFill: 0.75, maximum: 4) == 1.5)
        #expect(MaskBounds(minX: 0.45, minY: 0.45, maxX: 0.55, maxY: 0.5).zoom(toFill: 0.8, maximum: 4) == 4)
        #expect(MaskBounds(minX: 0, minY: 0, maxX: 1, maxY: 1).zoom(toFill: 0.8, maximum: 4) == 1)
        #expect(MaskBounds(minX: 0.5, minY: 0.5, maxX: 0.5, maxY: 0.5).zoom(toFill: 0.8, maximum: 4) == 1)
    }
}

extension AlphaMask {
    /// A mask drawn from a shape: each pixel is opaque when its center is inside.
    static func shape(
        size: Int = AlphaMask.standardSize,
        alpha: UInt8 = 255,
        _ inside: (NormalizedPoint) -> Bool
    ) -> AlphaMask {
        var alphas = [UInt8](repeating: 0, count: size * size)
        for row in 0..<size {
            for column in 0..<size {
                let center = NormalizedPoint(
                    x: (Double(column) + 0.5) / Double(size), y: (Double(row) + 0.5) / Double(size))
                if inside(center) { alphas[row * size + column] = alpha }
            }
        }
        return AlphaMask(width: size, height: size, alphas: alphas)!
    }

    /// A mask that is the same everywhere.
    static func uniform(_ alpha: UInt8, size: Int = 16) -> AlphaMask {
        AlphaMask(width: size, height: size, alphas: [UInt8](repeating: alpha, count: size * size))!
    }
}

/// An axis-aligned rectangle in normalized coordinates, for drawing test masks.
struct TestRect {
    var minX: Double
    var minY: Double
    var maxX: Double
    var maxY: Double

    func contains(_ point: NormalizedPoint) -> Bool {
        (minX...maxX).contains(point.x) && (minY...maxY).contains(point.y)
    }

    func insetBy(_ amount: Double) -> TestRect {
        TestRect(minX: minX + amount, minY: minY + amount, maxX: maxX - amount, maxY: maxY - amount)
    }

}
