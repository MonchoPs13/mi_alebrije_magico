import AlebrijeCore
import Foundation
import ImageIO
import SwiftUI
import Testing

@testable import MiAlebrije

@Suite("Image export")
@MainActor
struct ImageExporterTests {
    let catalog: Catalog

    init() throws {
        catalog = try CatalogLoader.load()
    }

    static let config = AlebrijeConfig(
        headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon",
        regions: [RegionKey(part: .body, region: "base"): RegionStyle(colorID: "color_turquesa", shineID: "gold")])

    @Test("A thumbnail is 512 × 512, transparent around the creature, and solid in its middle")
    func thumbnail() throws {
        let image = try ImageExporter.thumbnail(for: Self.config, catalog: catalog)
        #expect(image.width == 512 && image.height == 512)
        let pixels = try #require(RenderedPixels(image.cgImage))
        for corner in [(0, 0), (511, 0), (0, 511), (511, 511)] {
            #expect(pixels.pixel(column: corner.0, row: corner.1).alpha == 0, "corner \(corner)")
        }
        // The felino's torso is around the artboard's middle (scripts/make-placeholder-art.py).
        #expect(pixels.pixel(at: NormalizedPoint(x: 0.45, y: 0.55)).alpha > 240)
    }

    @Test("Any view renders at an exact pixel size, whatever the screen scale")
    func exactSize() throws {
        let image = try ImageExporter.render(Color.token(.bgNight), pixelSize: CGSize(width: 1080, height: 1440))
        #expect(image.width == 1080 && image.height == 1440)
        let pixels = try #require(RenderedPixels(image.cgImage))
        #expect(pixels.pixel(column: 1079, row: 1439).isClose(to: ColorToken.bgNight.rgba, tolerance: 3))
    }

    @Test("PNG keeps size and transparency; JPEG keeps size")
    func encodings() async throws {
        let image = try ImageExporter.thumbnail(for: Self.config, catalog: catalog)
        let (png, jpeg) = try await Task.detached {
            (try ImageEncoding.png(image), try ImageEncoding.jpeg(image))
        }.value
        let decodedPNG = try #require(Self.decode(png))
        #expect(decodedPNG.width == 512 && decodedPNG.height == 512)
        #expect(try #require(RenderedPixels(decodedPNG)).pixel(column: 0, row: 0).alpha == 0)
        let decodedJPEG = try #require(Self.decode(jpeg))
        #expect(decodedJPEG.width == 512 && decodedJPEG.height == 512)
        #expect(jpeg.starts(with: [0xFF, 0xD8]), "JPEG files start with FF D8")
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]), "PNG files start with \\x89PNG")
    }

    @Test("PDF §12: thumbnail render plus PNG encode takes under 250 ms")
    func speed() throws {
        // The first render loads art and fonts; saving happens long after the app has drawn the alebrije.
        _ = try ImageExporter.thumbnail(for: Self.config, catalog: catalog)
        // The best of 3: the shared cloud Mac sometimes pauses the simulator mid-measure (485 ms once, 2026-12-22).
        let clock = ContinuousClock()
        var times: [Duration] = []
        for _ in 0..<3 {
            times.append(
                try clock.measure {
                    let image = try ImageExporter.thumbnail(for: Self.config, catalog: catalog)
                    _ = try ImageEncoding.png(image)
                })
        }
        let best = try #require(times.min())
        #expect(best < .milliseconds(250), "took \(times)")
    }

    private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
