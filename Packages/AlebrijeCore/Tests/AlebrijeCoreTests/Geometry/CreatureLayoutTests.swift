import Foundation
import Testing

@testable import AlebrijeCore

@Suite("CreatureLayout")
struct CreatureLayoutTests {
    let catalog: Catalog

    init() throws {
        catalog = try CatalogFixture.sample()
    }

    func resolved(body: String, wings: String? = "wings_monarca", head: String = "head_jaguar") -> ResolvedAlebrije {
        catalog.resolve(AlebrijeConfig(headID: head, bodyID: body, wingsID: wings, tailID: "tail_dragon"))
    }

    static let combinations: [(String, String, Pose)] = ["head_jaguar", "head_xolo"].flatMap { head in
        ["body_felino", "body_ave"].flatMap { body in Pose.allCases.map { (head, body, $0) } }
    }

    @Test(
        "Every attach point lands on its anchor (plus the pose's offset), for every head × body × pose",
        arguments: combinations)
    func attachLandsOnAnchor(head: String, body: String, pose: Pose) throws {
        let alebrije = resolved(body: body, head: head)
        let layout = CreatureLayout(alebrije, pose: pose)
        let variant = try #require(alebrije.body.variants?[pose])
        #expect(layout.transform(for: .body) == .identity)
        for slot in [PartSlot.head, .wings, .tail] {
            let part = try #require(alebrije.part(for: slot))
            let attach = try #require(part.attach)
            let anchor = try #require(variant.anchors[slot])
            let offset = variant.attachments[slot]?.offset ?? .zero
            let placed = try #require(layout.transform(for: slot)).applying(to: attach)
            #expect(placed.isApproximatelyEqual(to: anchor + offset), "\(slot) in \(body) \(pose)")
        }
    }

    @Test("A pose's rotation turns the part around its attach point")
    func rotationAroundAttach() throws {
        // body_felino sitting turns the tail by 0.35 rad.
        let alebrije = resolved(body: "body_felino")
        let layout = CreatureLayout(alebrije, pose: .sitting)
        let transform = try #require(layout.transform(for: .tail))
        #expect(abs(transform.rotation - 0.35) < 1e-9)
        let tip = NormalizedPoint(x: 0.5, y: 0.5)
        let attach = try #require(alebrije.tail.attach)
        let anchor = NormalizedPoint(x: 0.20, y: 0.80)
        let placedTip = transform.applying(to: tip)
        let before = hypot(tip.x - attach.x, tip.y - attach.y)
        let after = hypot(placedTip.x - anchor.x, placedTip.y - anchor.y)
        #expect(abs(before - after) < 1e-9, "distances to the attach point are kept")
    }

    @Test("Draw order: default, zOrder override, and without wings")
    func drawOrder() {
        #expect(
            CreatureLayout(resolved(body: "body_felino"), pose: .standing).drawOrder == [.wings, .body, .head, .tail])
        #expect(CreatureLayout(resolved(body: "body_ave"), pose: .standing).drawOrder == [.tail, .wings, .body, .head])
        let wingless = CreatureLayout(resolved(body: "body_felino", wings: nil), pose: .flying)
        #expect(wingless.drawOrder == [.body, .head, .tail])
        #expect(wingless.transform(for: .wings) == nil)
        #expect(wingless.hitTestOrder == [.tail, .head, .body])
    }

    @Test("A touch converts back to the part's own artboard", arguments: Pose.allCases)
    func touchToPart(pose: Pose) throws {
        let layout = CreatureLayout(resolved(body: "body_felino"), pose: pose)
        let onHead = NormalizedPoint(x: 0.4, y: 0.6)
        let touch = try #require(layout.transform(for: .head)).applying(to: onHead)
        let back = try #require(layout.pointInPart(touch, slot: .head))
        #expect(back.isApproximatelyEqual(to: onHead))
        #expect(layout.pointInPart(touch, slot: .body) == touch, "the body's artboard is the creature's")
    }
}

@Suite("StickerPoseMapper")
struct StickerPoseMapperTests {
    @Test("Body stickers follow the PDF sitting decalTransform")
    func pdfSitting() throws {
        let body = try #require(try CatalogFixture.sample().part("body_felino"))
        let sticker = Sticker(stickerID: "s", part: .body, position: .center, scale: 1, rotation: 0.2)
        let placement = StickerPoseMapper.placement(of: sticker, pose: .sitting, body: body)
        #expect(placement.position.isApproximatelyEqual(to: NormalizedPoint(x: 0.495, y: 0.53)))
        #expect(abs(placement.scale - (0.95 * 0.9).squareRoot()) < 1e-9)
        #expect(abs(placement.rotation - 0.2) < 1e-9, "the PDF transform doesn't rotate")
    }

    @Test("An identity decalTransform leaves body stickers where they are", arguments: [Pose.standing, .flying])
    func identity(pose: Pose) throws {
        let body = try #require(try CatalogFixture.sample().part("body_felino"))
        let sticker = Sticker(
            stickerID: "s", part: .body, position: NormalizedPoint(x: 0.3, y: 0.7), scale: 1.5, rotation: 1)
        let placement = StickerPoseMapper.placement(of: sticker, pose: pose, body: body)
        #expect(placement == StickerPlacement(position: sticker.position, scale: 1.5, rotation: 1))
    }

    @Test("Head, wings and tail stickers are unchanged in every pose", arguments: [PartSlot.head, .wings, .tail])
    func otherParts(slot: PartSlot) throws {
        let body = try #require(try CatalogFixture.sample().part("body_felino"))
        let sticker = Sticker(
            stickerID: "s", part: slot, position: NormalizedPoint(x: 0.2, y: 0.4), scale: 0.8, rotation: -0.5)
        for pose in Pose.allCases {
            let placement = StickerPoseMapper.placement(of: sticker, pose: pose, body: body)
            #expect(placement == StickerPlacement(position: sticker.position, scale: 0.8, rotation: -0.5))
        }
    }

    @Test("A rotating decalTransform turns the sticker too")
    func rotatingDecal() {
        let turn = Affine2D.rotation(0.3, around: .center)
        let variant = BodyVariant(asset: "b", anchors: [:], decalTransform: turn)
        let body = PartDefinition(id: "b", slot: .body, regions: ["base"], variants: [.sitting: variant])
        let sticker = Sticker(stickerID: "s", part: .body, position: .center, rotation: 0.1)
        let placement = StickerPoseMapper.placement(of: sticker, pose: .sitting, body: body)
        #expect(placement.position.isApproximatelyEqual(to: .center))
        #expect(abs(placement.rotation - 0.4) < 1e-9)
        #expect(abs(placement.scale - 1) < 1e-9)
    }

    @Test("A placement's size is the base size times its scale, within 0.08…0.32 of the artboard")
    func size() {
        let body = PartDefinition(id: "b", slot: .body, regions: ["base"])
        for (scale, expected) in [(0.5, 0.08), (1, 0.16), (2, 0.32)] {
            let sticker = Sticker(stickerID: "s", part: .head, position: .center, scale: scale)
            let placement = StickerPoseMapper.placement(of: sticker, pose: .standing, body: body)
            #expect(abs(placement.size - expected) < 1e-12)
        }
    }
}
