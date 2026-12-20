import CoreGraphics
import SwiftUI
import Testing

@testable import MiAlebrije

/// The shapes drawn by code instead of art: papel picado flags (PDF §3, §5).
@Suite("Decorations")
struct DecorationTests {
    private let flag = CGRect(x: 0, y: 0, width: 40, height: 49)

    @Test("A flag is solid paper with cut-outs that show the background through")
    func flagHasHoles() {
        // Core Graphics answers the way the even-odd fill draws; SwiftUI's `Path.contains(_:eoFill:)` didn't on iOS 26.
        let path = PapelPicadoFlag.path(in: flag).cgPath
        let flowerCenter = CGPoint(x: flag.midX, y: (flag.maxY - flag.height * 0.12) * 0.58)
        let petal = CGPoint(x: flowerCenter.x, y: flowerCenter.y - flag.width * 0.11)
        let corner = CGPoint(x: 2, y: 2)
        #expect(path.contains(corner, using: .evenOdd))
        #expect(path.contains(flowerCenter, using: .evenOdd), "The flower's middle is paper")
        #expect(!path.contains(petal, using: .evenOdd), "Each petal is a hole")
    }

    @Test("A flag stays inside its rectangle, apart from the scallops' small dip")
    func flagFitsItsRectangle() {
        let bounds = PapelPicadoFlag.path(in: flag).boundingRect
        #expect(bounds.minX >= flag.minX && bounds.maxX <= flag.maxX)
        #expect(bounds.minY >= flag.minY && bounds.maxY <= flag.maxY)
    }

    @Test("Flags come in the six festive token colors")
    func flagColors() {
        #expect(PapelPicadoDrawing.colors.count == 6)
        #expect(Set(PapelPicadoDrawing.colors).count == 6)
    }
}
