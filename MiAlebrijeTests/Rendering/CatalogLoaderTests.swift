import AlebrijeCore
import CoreGraphics
import Testing
import UIKit

@testable import MiAlebrije

@Suite("Catalog in the app")
struct CatalogLoaderTests {
    @Test("The bundled catalog.json loads with no errors and holds the M0 set (PDF §13)")
    func loads() throws {
        let catalog = try CatalogLoader.load()
        #expect(catalog.parts(in: .head).count == 2)
        #expect(catalog.parts(in: .body).count == 2)
        #expect(catalog.parts(in: .wings).count == 1)
        #expect(catalog.parts(in: .tail).count == 1)
        #expect(!catalog.validate().contains { $0.severity == .error })
    }

    @Test("Every image the catalog needs is in the app")
    func everyImageExists() throws {
        let catalog = try CatalogLoader.load()
        let missing = catalog.requiredAssetNames().filter { !ArtLibrary.app.has($0) }.sorted()
        #expect(missing.isEmpty, "missing: \(missing)")
    }

    @Test("A bundle without catalog.json reports it as missing")
    func missingFile() {
        let error = #expect(throws: CatalogLoader.LoadError.self) {
            try CatalogLoader.load(from: Bundle(for: BundleMarker.self))
        }
        guard case .missing? = error else {
            Issue.record("expected .missing, got \(String(describing: error))")
            return
        }
    }
}

/// Finds the test bundle, which has no catalog.json.
private final class BundleMarker {}

@Suite("Geometry bridge")
struct GeometryBridgeTests {
    static let side: CGFloat = 300

    @Test("A part's transform moves points the same way in points as on the artboard", arguments: Pose.allCases)
    func transformsAgree(pose: Pose) throws {
        let catalog = try CatalogLoader.load()
        let alebrije = catalog.resolve(
            AlebrijeConfig(
                headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon"))
        let layout = CreatureLayout(alebrije, pose: pose)
        for slot in PartSlot.allCases {
            let transform = try #require(layout.transform(for: slot))
            for point in [NormalizedPoint(x: 0.1, y: 0.2), NormalizedPoint(x: 0.75, y: 0.9), .center] {
                let expected = transform.applying(to: point).cgPoint(side: Self.side)
                let actual = point.cgPoint(side: Self.side).applying(transform.cgAffineTransform(side: Self.side))
                #expect(abs(actual.x - expected.x) < 1e-9 && abs(actual.y - expected.y) < 1e-9, "\(slot) \(pose)")
            }
        }
    }

    @Test("Points convert both ways")
    func pointsRoundTrip() {
        let point = CGPoint(x: 75, y: 240)
        let normalized = NormalizedPoint(point, side: Self.side)
        #expect(normalized == NormalizedPoint(x: 0.25, y: 0.8))
        #expect(normalized.cgPoint(side: Self.side) == point)
    }

    @Test("A rotation keeps its direction (y down on both sides)")
    func rotationDirection() {
        // A quarter turn takes the right-hand point to the bottom on screen in both systems.
        let turn = Affine2D.rotation(.pi / 2).cgAffineTransform(side: Self.side)
        let moved = CGPoint(x: 100, y: 0).applying(turn)
        #expect(abs(moved.x) < 1e-9 && abs(moved.y - 100) < 1e-9)
    }
}
