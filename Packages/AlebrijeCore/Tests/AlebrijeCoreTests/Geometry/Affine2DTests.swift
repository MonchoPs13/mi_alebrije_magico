import Foundation
import Testing

@testable import AlebrijeCore

@Suite("NormalizedPoint")
struct NormalizedPointTests {
    @Test("Encodes as a two-element array")
    func encodesAsArray() throws {
        let data = try JSONEncoder().encode(NormalizedPoint(x: 0.7, y: 0.3))
        #expect(String(decoding: data, as: UTF8.self) == "[0.7,0.3]")
    }

    @Test("Decodes from a two-element array")
    func decodesFromArray() throws {
        let point = try JSONDecoder().decode(NormalizedPoint.self, from: Data("[0.12, 0.45]".utf8))
        #expect(point == NormalizedPoint(x: 0.12, y: 0.45))
    }

    @Test("Rejects arrays of the wrong length", arguments: ["[]", "[0.5]", "[0.1, 0.2, 0.3]"])
    func rejectsWrongLength(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(NormalizedPoint.self, from: Data(json.utf8))
        }
    }

    @Test("Knows whether it lies on the artboard")
    func artboardBounds() {
        #expect(NormalizedPoint(x: 0, y: 1).isOnArtboard)
        #expect(NormalizedPoint.center.isOnArtboard)
        #expect(!NormalizedPoint(x: -0.01, y: 0.5).isOnArtboard)
        #expect(!NormalizedPoint(x: 0.5, y: 1.2).isOnArtboard)
    }

    @Test("Adds and subtracts component by component")
    func arithmetic() {
        let sum = NormalizedPoint(x: 0.25, y: 0.5) + NormalizedPoint(x: 0.25, y: 0.25)
        #expect(sum.isApproximatelyEqual(to: NormalizedPoint(x: 0.5, y: 0.75)))
        let difference = NormalizedPoint(x: 0.7, y: 0.3) - NormalizedPoint(x: 0.2, y: 0.1)
        #expect(difference.isApproximatelyEqual(to: NormalizedPoint(x: 0.5, y: 0.2)))
    }
}

@Suite("Affine2D")
struct Affine2DTests {
    /// The sitting pose's decalTransform from the PDF §6 catalog example.
    static let pdfSitting = Affine2D(a: 0.95, b: 0, c: 0, d: 0.9, tx: 0.02, ty: 0.08)

    @Test("Identity leaves points unchanged")
    func identity() {
        let point = NormalizedPoint(x: 0.3, y: 0.8)
        #expect(Affine2D.identity.applying(to: point) == point)
    }

    @Test("Applies like CGAffineTransform: x' = a·x + c·y + tx, y' = b·x + d·y + ty")
    func applyFormula() {
        let transform = Affine2D(a: 2, b: 3, c: 5, d: 7, tx: 11, ty: 13)
        let result = transform.applying(to: NormalizedPoint(x: 1, y: 2))
        #expect(result == NormalizedPoint(x: 2 + 10 + 11, y: 3 + 14 + 13))
    }

    @Test("Maps a sticker with the PDF sitting example")
    func pdfSittingExample() {
        let mapped = Self.pdfSitting.applying(to: NormalizedPoint(x: 0.5, y: 0.5))
        #expect(mapped.isApproximatelyEqual(to: NormalizedPoint(x: 0.495, y: 0.53)))
    }

    @Test("concatenating applies self first, then the argument")
    func concatenationOrder() {
        let scaleThenMove = Affine2D.scale(2).concatenating(.translation(x: 1, y: 0))
        #expect(scaleThenMove.applying(to: NormalizedPoint(x: 1, y: 1)) == NormalizedPoint(x: 3, y: 2))
        let moveThenScale = Affine2D.translation(x: 1, y: 0).concatenating(.scale(2))
        #expect(moveThenScale.applying(to: NormalizedPoint(x: 1, y: 1)) == NormalizedPoint(x: 4, y: 2))
    }

    @Test("Rotation turns the x axis toward y (clockwise on screen)")
    func rotationDirection() {
        let rotated = Affine2D.rotation(.pi / 2).applying(to: NormalizedPoint(x: 1, y: 0))
        #expect(rotated.isApproximatelyEqual(to: NormalizedPoint(x: 0, y: 1)))
    }

    @Test("Rotation around a pivot keeps the pivot fixed")
    func rotationAroundPivot() {
        let pivot = NormalizedPoint(x: 0.4, y: 0.6)
        let transform = Affine2D.rotation(0.7, around: pivot)
        #expect(transform.applying(to: pivot).isApproximatelyEqual(to: pivot))
        let moved = transform.applying(to: NormalizedPoint(x: 0.5, y: 0.6))
        let distance = hypot(moved.x - pivot.x, moved.y - pivot.y)
        #expect(abs(distance - 0.1) < 1e-9)
    }

    @Test(
        "Inverse undoes the transform",
        arguments: [
            Affine2DTests.pdfSitting,
            Affine2D.rotation(0.3, around: NormalizedPoint(x: 0.7, y: 0.3)),
            Affine2D(a: 1.2, b: 0.1, c: -0.2, d: 0.8, tx: -0.05, ty: 0.3),
            Affine2D.identity,
        ]
    )
    func inverseRoundTrip(transform: Affine2D) throws {
        let inverse = try #require(transform.inverted())
        #expect(transform.concatenating(inverse).isApproximatelyEqual(to: .identity))
        #expect(inverse.concatenating(transform).isApproximatelyEqual(to: .identity))
        let point = NormalizedPoint(x: 0.31, y: 0.77)
        #expect(inverse.applying(to: transform.applying(to: point)).isApproximatelyEqual(to: point))
    }

    @Test("A transform that collapses the plane has no inverse")
    func singular() {
        #expect(Affine2D.scale(0).inverted() == nil)
        #expect(Affine2D(a: 1, b: 2, c: 2, d: 4, tx: 0, ty: 0).inverted() == nil)
    }

    @Test("Reports rotation and uniform scale")
    func rotationAndScale() {
        let transform = Affine2D.rotation(0.5).concatenating(.scale(1.5))
        #expect(abs(transform.rotation - 0.5) < 1e-9)
        #expect(abs(transform.scale - 1.5) < 1e-9)
        #expect(abs(Self.pdfSitting.scale - (0.95 * 0.9).squareRoot()) < 1e-9)
    }

    @Test("Encodes and decodes as [a, b, c, d, tx, ty]")
    func codable() throws {
        let data = try JSONEncoder().encode(Self.pdfSitting)
        #expect(String(decoding: data, as: UTF8.self) == "[0.95,0,0,0.9,0.02,0.08]")
        let decoded = try JSONDecoder().decode(Affine2D.self, from: Data("[1, 0, 0, 1, 0, 0]".utf8))
        #expect(decoded == .identity)
    }

    @Test(
        "Rejects arrays that aren't six numbers",
        arguments: ["[1, 0, 0, 1, 0]", "[1, 0, 0, 1, 0, 0, 0]", "[1, \"x\", 0, 1, 0, 0]"])
    func rejectsMalformed(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Affine2D.self, from: Data(json.utf8))
        }
    }
}
