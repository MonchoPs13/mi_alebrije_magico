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
///
/// Paint, hit-testing and stickers run over every head × body of the catalog, with and without wings (the M0 exit,
/// PDF §13). With the full PDF §9 content that product grows to hundreds of creatures; switch then to each part
/// once with the default others (SPEC-rendering §5).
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
    /// A point on the felino's belly, De pie (from `scripts/make-placeholder-art.py`).
    nonisolated static let belly = NormalizedPoint(x: 0.47, y: 0.67)

    let catalog: Catalog
    let masks = MaskCache(art: .app)

    init() throws {
        catalog = try CatalogLoader.load()
    }

    @Test(
        "Paint stays inside its region's lines, for every head × body, with and without wings", arguments: Pose.allCases
    )
    func paintStaysInside(pose: Pose) throws {
        for base in matrix {
            let alebrije = catalog.resolve(base)
            let layout = CreatureLayout(alebrije, pose: pose)
            for slot in layout.drawOrder {
                let part = try #require(alebrije.part(for: slot))
                var config = base
                for (index, region) in part.regions.enumerated() {
                    config.regions[RegionKey(part: slot, region: region)] = RegionStyle(colorID: Self.palette[index])
                }
                let name = "paint-\(Self.name(base))-\(slot.rawValue)-\(pose.rawValue)"
                let pixels = try render(config, pose: pose, name: name, attach: base == matrix.first)
                for (index, region) in part.regions.enumerated() {
                    let color = try #require(catalog.color(Self.palette[index])).rgba
                    let regionMask = try #require(masks.mask(asset: part.asset(for: pose), layer: .region(region)))
                    var painted = 0
                    var outside: [String] = []
                    for row in 0..<pixels.height {
                        for column in 0..<pixels.width where pixels.pixel(column: column, row: row).shows(color) {
                            painted += 1
                            let point = try #require(
                                layout.pointInPart(pixels.point(column: column, row: row), slot: slot))
                            if !regionMask.covers(point, within: Self.edgeTolerance) {
                                outside.append("(\(column), \(row))")
                            }
                        }
                    }
                    #expect(painted >= 10, "\(name) \(region): only \(painted) painted pixels show")
                    #expect(outside.isEmpty, "\(name) \(region): paint outside its mask at \(outside.prefix(8))")
                }
            }
        }
    }

    @Test("A tap inside any visible region finds that region, for every part of the M0 set", arguments: Pose.allCases)
    func hitTestingFindsEveryRegion(pose: Pose) throws {
        for config in matrix {
            let alebrije = catalog.resolve(config)
            let layout = CreatureLayout(alebrije, pose: pose)
            let parts = try Dictionary(
                uniqueKeysWithValues: layout.drawOrder.map { ($0, try PartMasks($0, alebrije, layout, pose, masks)) })
            for (index, slot) in layout.drawOrder.enumerated() {
                let part = try #require(alebrije.part(for: slot))
                let toCreature = try #require(layout.transform(for: slot))
                let above = layout.drawOrder[(index + 1)...]
                for region in part.regions {
                    let mask = try #require(masks.mask(asset: part.asset(for: pose), layer: .region(region)))
                    // The first point well inside the region, off the outline, that no part drawn above covers. Thin
                    // diagonal shapes (body_ave's legs in flight) have no pixel 2 px clear of the outline, so 1 px is
                    // the fallback.
                    var visible: NormalizedPoint?
                    for radius in [Self.edgeTolerance, 1] where visible == nil {
                        visible = mask.firstSolidPoint(radius: radius) { inPart in
                            let point = toCreature.applying(to: inPart)
                            return parts[slot]?.coverage(at: point, radius: radius) == .inside
                                && above.allSatisfy { parts[$0]?.coverage(at: point) == .outside }
                        }.map { toCreature.applying(to: $0) }
                    }
                    let label = "\(Self.name(config)) \(pose) \(part.id).\(region)"
                    guard let point = visible else {
                        Issue.record("\(label): no visible point to tap")
                        continue
                    }
                    let found = RegionHitTester.region(at: point, in: alebrije, pose: pose) {
                        masks.mask(asset: $0, layer: $1)
                    }
                    #expect(
                        found == RegionKey(part: slot, region: region),
                        "\(label) at \(point): found \(String(describing: found))")
                }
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
        // Not the felino's body over its wings: in the placeholder art only the tip of the wing root reaches under
        // the torso, so there's nothing to probe. The order is the same default one the tail case checks.
        arguments: [
            (Self.ave, PartSlot.body, PartSlot.wings),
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

    @Test("A sticker placed on the belly De pie stays on the body, for every body", arguments: Pose.allCases)
    func stickerStaysOnBody(pose: Pose) throws {
        for body in catalog.parts(in: .body) {
            var config = Self.felino
            config.bodyID = body.id
            // The middle of the belly De pie, where a child would put a flower.
            let standingBelly = try #require(masks.mask(asset: body.asset(for: .standing), layer: .region("belly")))
            let middle = standingBelly.center
            let position = try #require(
                standingBelly.solidPoints(radius: 4).min { $0.distance(to: middle) < $1.distance(to: middle) })
            let sticker = Sticker(stickerID: "sticker_cempasuchil", part: .body, position: position)
            config.stickers = [sticker]
            let alebrije = catalog.resolve(config)
            let center = StickerPoseMapper.placement(of: sticker, pose: pose, body: alebrije.body).position
            let layout = CreatureLayout(alebrije, pose: pose)
            let onScreen = try #require(layout.transform(for: .body)).applying(to: center)
            #expect(
                try PartMasks(.body, alebrije, layout, pose, masks).coverage(at: onScreen) == .inside,
                "\(body.id) \(pose): the sticker's center \(onScreen) is off the body")

            let pixels = try render(config, pose: pose, name: "sticker-\(body.id)-\(pose.rawValue)")
            // The placeholder flower's yellow center (scripts/make-placeholder-art.py).
            let flowerCenter = RGBA(rgb: 0xFAC726)
            #expect(
                pixels.pixel(at: onScreen).isClose(to: flowerCenter),
                "\(body.id) \(pose): center is \(pixels.pixel(at: onScreen))")

            let hidden = try render(
                config, pose: pose, stickers: false, name: "no-sticker-\(body.id)-\(pose.rawValue)", attach: false)
            #expect(
                hidden.pixel(at: onScreen).isUnpaintedWhite,
                "\(body.id) \(pose): showsStickers: false still shows \(hidden.pixel(at: onScreen))")
        }
    }

    @Test("Shine changes its region and stays inside it", arguments: ["gold", "rainbow", "stars"])
    func shineStaysInside(shine: String) throws {
        try expectBellyChangeStaysInside(pose: .sitting, name: "shine-\(shine)") { $0.shineID = shine }
    }

    @Test(
        "A pattern changes its region and stays inside it, in every pose",
        arguments: ["pattern_puntos", "pattern_rayas"], Pose.allCases)
    func patternStaysInside(pattern: String, pose: Pose) throws {
        try expectBellyChangeStaysInside(pose: pose, name: "\(pattern)-\(pose.rawValue)") { style in
            style.patternID = pattern
            style.patternColorID = "color_morado"
        }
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

    /// Every head × body of the catalog, with the default wings and without wings, and the default tail.
    private var matrix: [AlebrijeConfig] {
        let wings: [String?] = [catalog.defaultPartID(for: .wings), nil]
        return catalog.parts(in: .head).flatMap { head in
            catalog.parts(in: .body).flatMap { body in
                wings.map { wingsID in
                    AlebrijeConfig(
                        headID: head.id, bodyID: body.id, wingsID: wingsID, tailID: catalog.defaultPartID(for: .tail))
                }
            }
        }
    }

    /// A short name for a config in messages and attachment names.
    private static func name(_ config: AlebrijeConfig) -> String {
        "\(config.headID)+\(config.bodyID)+\(config.wingsID ?? "sin_alas")"
    }

    /// Paints the felino's belly turquesa, renders it with and without `change`, and expects the change to show
    /// (at least 10 pixels differ) only inside the belly's mask.
    /// - Parameters:
    ///   - pose: The pose to render.
    ///   - name: The name of the attached render.
    ///   - change: What to add to the belly's style, such as a shine or a pattern.
    /// - Throws: When the view doesn't render or a mask is missing.
    private func expectBellyChangeStaysInside(
        pose: Pose, name: String, change: (inout RegionStyle) -> Void
    ) throws {
        let belly = RegionKey(part: .body, region: "belly")
        var plain = Self.felino
        plain.regions[belly] = RegionStyle(colorID: "color_turquesa")
        var changed = plain
        var style = try #require(changed.regions[belly])
        change(&style)
        changed.regions[belly] = style
        let before = try render(plain, pose: pose, name: "\(name)-before")
        let after = try render(changed, pose: pose, name: name)

        let alebrije = catalog.resolve(changed)
        let layout = CreatureLayout(alebrije, pose: pose)
        let mask = try #require(masks.mask(asset: alebrije.body.asset(for: pose), layer: .region("belly")))
        var differing = 0
        var outside: [String] = []
        for row in 0..<after.height {
            for column in 0..<after.width {
                let old = before.pixel(column: column, row: row)
                let new = after.pixel(column: column, row: row)
                let difference = max(abs(old.red - new.red), abs(old.green - new.green), abs(old.blue - new.blue))
                guard difference > 24 else { continue }
                differing += 1
                let point = try #require(layout.pointInPart(after.point(column: column, row: row), slot: .body))
                if !mask.covers(point, within: Self.edgeTolerance) {
                    outside.append("(\(column), \(row))")
                }
            }
        }
        #expect(differing >= 10, "\(name) changed only \(differing) pixels")
        #expect(outside.isEmpty, "\(name) drew outside the belly at \(outside.prefix(8))")
    }

    /// Renders the view at 256 × 256 and, unless asked not to, attaches the image to the test results.
    private func render(
        _ config: AlebrijeConfig, pose: Pose, stickers: Bool = true, name: String, attach: Bool = true
    ) throws
        -> RenderedPixels
    {
        let view = AlebrijeView(config: config, pose: pose, animated: false, showsStickers: stickers)
            .frame(width: CGFloat(Self.side), height: CGFloat(Self.side))
            .environment(\.catalog, catalog)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.cgImage, "ImageRenderer produced no image")
        if attach, let png = UIImage(cgImage: image).pngData() {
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
    /// - Parameters:
    ///   - point: The point, in creature space.
    ///   - radius: How far from the outline and the region's edge, in mask pixels, still counts as `.edge`.
    /// - Returns: Inside, on the edge, or outside.
    func coverage(at point: NormalizedPoint, radius: Int = AlebrijeProbeTests.edgeTolerance) -> Coverage {
        let inPart = toPart.applying(to: point)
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

    /// Points well inside the mask (every pixel within `radius` fully opaque), every other pixel, top to bottom.
    func solidPoints(radius: Int) -> [NormalizedPoint] {
        var points: [NormalizedPoint] = []
        _ = firstSolidPoint(radius: radius) { point in
            points.append(point)
            return false
        }
        return points
    }

    /// The first point well inside the mask, scanning like ``solidPoints(radius:)``, that passes `test`. It stops
    /// there, so the tap probe doesn't scan every pixel of every region (it took 7 minutes on the cloud Mac).
    /// - Parameters:
    ///   - radius: How many pixels around the point must be fully opaque.
    ///   - test: Whether the point is the one wanted.
    /// - Returns: The point, or `nil` if none passes.
    func firstSolidPoint(radius: Int, where test: (NormalizedPoint) -> Bool) -> NormalizedPoint? {
        for row in stride(from: 0, to: height, by: 2) {
            for column in stride(from: 0, to: width, by: 2) {
                let point = NormalizedPoint(
                    x: (Double(column) + 0.5) / Double(width), y: (Double(row) + 0.5) / Double(height))
                if isSolid(at: point, within: radius) && test(point) { return point }
            }
        }
        return nil
    }

    /// The middle of the mask's opaque pixels.
    var center: NormalizedPoint {
        var x = 0.0
        var y = 0.0
        var count = 0.0
        for row in 0..<height {
            for column in 0..<width where alpha(column: column, row: row) > 0.5 {
                x += Double(column) + 0.5
                y += Double(row) + 0.5
                count += 1
            }
        }
        guard count > 0 else { return .center }
        return NormalizedPoint(x: x / count / Double(width), y: y / count / Double(height))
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

extension NormalizedPoint {
    /// Straight-line distance on the artboard.
    fileprivate func distance(to other: NormalizedPoint) -> Double {
        hypot(x - other.x, y - other.y)
    }
}
