import AlebrijeCore
import Foundation
import SwiftUI
import Testing
import UIKit

@testable import MiAlebrije

/// Pixel probes of `AlebrijeView` (SPEC-rendering §5, ADR 0012): render the real view with the placeholder art and
/// check rules that hold for any art, instead of comparing against stored reference images.
///
/// Renders are 256 × 256, the size of the masks, so one rendered pixel is one mask pixel (parts are only moved
/// and turned, never scaled). The screenshots are attached to the test results for a person to look at.
@Suite("AlebrijeView pixel probes")
@MainActor
struct AlebrijeProbeTests {
    nonisolated static let side = 256
    /// How far paint may spread past its mask's edge, in pixels: antialiasing plus rotated parts.
    nonisolated static let edgeTolerance = 2
    nonisolated static let palette = [
        "color_rosa_mexicano", "color_naranja_cempasuchil", "color_turquesa", "color_amarillo", "color_morado",
    ]
    nonisolated static let felino = AlebrijeConfig(
        headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon")
    nonisolated static let ave = AlebrijeConfig(
        headID: "head_xolo", bodyID: "body_ave", wingsID: "wings_monarca", tailID: "tail_dragon")
    /// A point on the felino's torso and one on its belly, De pie (from `scripts/make-placeholder-art.py`).
    nonisolated static let torso = NormalizedPoint(x: 0.47, y: 0.6)
    nonisolated static let belly = NormalizedPoint(x: 0.47, y: 0.67)

    let catalog: Catalog
    let masks = MaskCache(art: .app)

    init() throws {
        catalog = try CatalogLoader.load()
    }

    @Test("Paint stays inside its region's lines", arguments: Pose.allCases)
    func paintStaysInside(pose: Pose) throws {
        for slot in PartSlot.allCases {
            let part = try #require(catalog.resolve(Self.felino).part(for: slot))
            var config = Self.felino
            for (index, region) in part.regions.enumerated() {
                config.regions[RegionKey(part: slot, region: region)] = RegionStyle(colorID: Self.palette[index])
            }
            let pixels = try render(config, pose: pose, name: "paint-\(slot.rawValue)-\(pose.rawValue)")
            let alebrije = catalog.resolve(config)
            let layout = CreatureLayout(alebrije, pose: pose)
            let mask = { (region: String) in self.masks.mask(asset: part.asset(for: pose), layer: .region(region)) }
            for (index, region) in part.regions.enumerated() {
                let color = try #require(catalog.color(Self.palette[index])).rgba
                let regionMask = try #require(mask(region))
                var painted = 0
                var outside: [String] = []
                for row in 0..<pixels.height {
                    for column in 0..<pixels.width where pixels.pixel(column: column, row: row).shows(color) {
                        painted += 1
                        let point = try #require(layout.pointInPart(pixels.point(column: column, row: row), slot: slot))
                        if !regionMask.covers(point, within: Self.edgeTolerance) {
                            outside.append("(\(column), \(row))")
                        }
                    }
                }
                #expect(painted >= 10, "\(part.id).\(region) in \(pose) shows only \(painted) painted pixels")
                #expect(
                    outside.isEmpty, "\(part.id).\(region) in \(pose): paint outside its mask at \(outside.prefix(8))")
            }
        }
    }

    @Test(
        "Unpainted regions are white; paint fills a hand-measured point; the corners stay clear",
        arguments: Pose.allCases)
    func unpaintedIsWhite(pose: Pose) throws {
        let decal = try #require(catalog.resolve(Self.felino).body.variants?[pose]).decalTransform
        let belly = decal.applying(to: Self.belly)
        let plain = try render(Self.felino, pose: pose, name: "plain-\(pose.rawValue)")
        #expect(plain.pixel(at: belly).isUnpaintedWhite, "belly is \(plain.pixel(at: belly))")
        for corner in [NormalizedPoint(x: 0.01, y: 0.01), NormalizedPoint(x: 0.99, y: 0.99)] {
            #expect(plain.pixel(at: corner).alpha < 13, "corner \(corner) is \(plain.pixel(at: corner))")
        }

        var config = Self.felino
        config.regions[RegionKey(part: .body, region: "belly")] = RegionStyle(colorID: "color_turquesa")
        let painted = try render(config, pose: pose, name: "belly-\(pose.rawValue)")
        let turquesa = try #require(catalog.color("color_turquesa")).rgba
        #expect(painted.pixel(at: belly).shows(turquesa), "belly is \(painted.pixel(at: belly))")
    }

    @Test(
        "Draw order: the part drawn later covers the one under it",
        arguments: [
            (Self.felino, PartSlot.body, PartSlot.wings),
            (Self.ave, .body, .wings),
            (Self.felino, .tail, .body),  // default order: the tail is last
            (Self.ave, .body, .tail),  // body_ave's zOrder puts the tail first
        ])
    func drawOrder(config: AlebrijeConfig, top: PartSlot, under: PartSlot) throws {
        for pose in Pose.allCases {
            let alebrije = catalog.resolve(config)
            let layout = CreatureLayout(alebrije, pose: pose)
            var painted = config
            for slot in [top, under] {
                let part = try #require(alebrije.part(for: slot))
                let colorID = slot == top ? "color_turquesa" : "color_rosa_mexicano"
                for region in part.regions {
                    painted.regions[RegionKey(part: slot, region: region)] = RegionStyle(colorID: colorID)
                }
            }
            let pixels = try render(painted, pose: pose, name: "order-\(alebrije.body.id)-\(top)-\(pose.rawValue)")
            let topIndex = try #require(layout.drawOrder.firstIndex(of: top))
            #expect(layout.drawOrder.firstIndex(of: under).map { $0 < topIndex } == true)
            let above = layout.drawOrder[(topIndex + 1)...]

            let parts = try Dictionary(
                uniqueKeysWithValues: layout.drawOrder.map { ($0, try PartMasks($0, alebrije, layout, pose, masks)) })
            var overlap: [(column: Int, row: Int)] = []
            // Every other pixel is plenty, and keeps the debug build fast.
            for row in stride(from: 0, to: pixels.height, by: 2) {
                for column in stride(from: 0, to: pixels.width, by: 2) {
                    let point = pixels.point(column: column, row: row)
                    let clear =
                        parts[top]?.coverage(at: point) == .inside
                        && parts[under]?.coverage(at: point) == .inside
                        && above.allSatisfy { parts[$0]?.coverage(at: point) == .outside }
                    if clear { overlap.append((column, row)) }
                }
            }
            #expect(overlap.count >= 5, "\(alebrije.body.id) \(top)/\(under) in \(pose): no overlap to probe")
            let turquesa = try #require(catalog.color("color_turquesa")).rgba
            let wrong = overlap.filter { !pixels.pixel(column: $0.column, row: $0.row).shows(turquesa) }
            #expect(wrong.isEmpty, "\(alebrije.body.id): \(under) shows over \(top) in \(pose) at \(wrong.prefix(8))")
        }
    }

    @Test("A sticker placed on the torso De pie stays on the body", arguments: Pose.allCases)
    func stickerStaysOnBody(pose: Pose) throws {
        var config = Self.felino
        let sticker = Sticker(stickerID: "sticker_cempasuchil", part: .body, position: Self.torso)
        config.stickers = [sticker]
        let alebrije = catalog.resolve(config)
        let center = StickerPoseMapper.placement(of: sticker, pose: pose, body: alebrije.body).position
        let layout = CreatureLayout(alebrije, pose: pose)
        let onScreen = try #require(layout.transform(for: .body)).applying(to: center)
        #expect(try PartMasks(.body, alebrije, layout, pose, masks).coverage(at: onScreen) == .inside)

        let pixels = try render(config, pose: pose, name: "sticker-\(pose.rawValue)")
        // The placeholder flower's yellow center (scripts/make-placeholder-art.py).
        let flowerCenter = RGBA(rgb: 0xFAC726)
        #expect(pixels.pixel(at: onScreen).isClose(to: flowerCenter), "center is \(pixels.pixel(at: onScreen))")

        let hidden = try render(config, pose: pose, stickers: false, name: "no-sticker-\(pose.rawValue)")
        #expect(
            hidden.pixel(at: onScreen).isUnpaintedWhite,
            "showsStickers: false still shows \(hidden.pixel(at: onScreen))")
    }

    @Test("Shine changes its region and stays inside it", arguments: ["gold", "rainbow", "stars"])
    func shineStaysInside(shine: String) throws {
        let pose = Pose.sitting
        let belly = RegionKey(part: .body, region: "belly")
        var plain = Self.felino
        plain.regions[belly] = RegionStyle(colorID: "color_turquesa")
        var shined = plain
        shined.regions[belly]?.shineID = shine
        let before = try render(plain, pose: pose, name: "shine-none")
        let after = try render(shined, pose: pose, name: "shine-\(shine)")

        let alebrije = catalog.resolve(shined)
        let layout = CreatureLayout(alebrije, pose: pose)
        let mask = try #require(masks.mask(asset: alebrije.body.asset(for: pose), layer: .region("belly")))
        var changed = 0
        var outside: [String] = []
        for row in 0..<after.height {
            for column in 0..<after.width {
                let old = before.pixel(column: column, row: row)
                let new = after.pixel(column: column, row: row)
                let difference = max(abs(old.red - new.red), abs(old.green - new.green), abs(old.blue - new.blue))
                guard difference > 24 else { continue }
                changed += 1
                let point = try #require(layout.pointInPart(after.point(column: column, row: row), slot: .body))
                if !mask.covers(point, within: Self.edgeTolerance) {
                    outside.append("(\(column), \(row))")
                }
            }
        }
        #expect(changed >= 10, "\(shine) changed only \(changed) pixels")
        #expect(outside.isEmpty, "\(shine) drew outside the belly at \(outside.prefix(8))")
    }

    @Test("VoiceOver reads the part names")
    func accessibilityLabel() {
        #expect(
            AlebrijeView.accessibilityLabel(for: catalog.resolve(Self.felino))
                == "Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón")
        var noWings = Self.ave
        noWings.wingsID = nil
        #expect(
            AlebrijeView.accessibilityLabel(for: catalog.resolve(noWings))
                == "Alebrije: cabeza Xolo, cuerpo Ave, sin alas, cola Dragón")
    }

    // MARK: - Helpers

    /// Renders the view at 256 × 256 and attaches the image to the test results.
    private func render(_ config: AlebrijeConfig, pose: Pose, stickers: Bool = true, name: String) throws
        -> RenderedPixels
    {
        let view = AlebrijeView(config: config, pose: pose, animated: false, showsStickers: stickers)
            .frame(width: CGFloat(Self.side), height: CGFloat(Self.side))
            .environment(\.catalog, catalog)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.cgImage, "ImageRenderer produced no image")
        if let png = UIImage(cgImage: image).pngData() {
            Attachment.record(png, named: "\(name).png")
        }
        return try #require(RenderedPixels(image))
    }
}

/// Where a point is relative to one part, for the draw-order probe.
private enum Coverage {
    /// Well inside the part's regions, away from its line art.
    case inside
    /// Clearly outside the part and its line art.
    case outside
    /// Near an edge; the probe skips it.
    case edge
}

/// One part's masks in one pose, loaded once.
private struct PartMasks {
    let regions: [AlphaMask]
    let line: AlphaMask?
    let toPart: Affine2D

    init(
        _ slot: PartSlot, _ alebrije: ResolvedAlebrije, _ layout: CreatureLayout, _ pose: Pose, _ cache: MaskCache
    ) throws {
        let part = try #require(alebrije.part(for: slot))
        let asset = part.asset(for: pose)
        regions = part.regions.compactMap { cache.mask(asset: asset, layer: .region($0)) }
        line = cache.mask(asset: asset, layer: .lineArt)
        toPart = try #require(layout.transform(for: slot)?.inverted())
    }

    /// Where a creature point is relative to this part.
    func coverage(at point: NormalizedPoint) -> Coverage {
        let inPart = toPart.applying(to: point)
        let radius = AlebrijeProbeTests.edgeTolerance
        let onLine = line?.covers(inPart, within: radius) ?? false
        if !onLine && !regions.contains(where: { $0.covers(inPart, within: radius) }) {
            return .outside
        }
        return !onLine && regions.contains { $0.isSolid(at: inPart, within: radius) } ? .inside : .edge
    }
}

extension AlphaMask {
    /// Whether any mask pixel within `radius` pixels of the point is above half.
    func covers(_ point: NormalizedPoint, within radius: Int) -> Bool {
        neighborhood(of: point, radius: radius).contains { $0 > 0.5 }
    }

    /// Whether every mask pixel within `radius` pixels of the point is fully opaque.
    func isSolid(at point: NormalizedPoint, within radius: Int) -> Bool {
        let values = neighborhood(of: point, radius: radius)
        return !values.isEmpty && values.allSatisfy { $0 > 0.99 }
    }

    private func neighborhood(of point: NormalizedPoint, radius: Int) -> [Double] {
        let column = Int((point.x * Double(width)).rounded(.down))
        let row = Int((point.y * Double(height)).rounded(.down))
        var values: [Double] = []
        for dy in -radius...radius {
            for dx in -radius...radius {
                values.append(alpha(column: column + dx, row: row + dy))
            }
        }
        return values
    }
}
