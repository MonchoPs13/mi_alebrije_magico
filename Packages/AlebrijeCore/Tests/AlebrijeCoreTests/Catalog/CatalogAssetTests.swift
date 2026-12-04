import Testing

@testable import AlebrijeCore

@Suite("Catalog required assets")
struct CatalogAssetTests {
    @Test("Naming rules")
    func naming() {
        #expect(AssetNames.lineArt("body_jaguar_sitting") == "body_jaguar_sitting_line")
        #expect(AssetNames.shading("head_xolo") == "head_xolo_shading")
        #expect(AssetNames.mask("body_jaguar_sitting", region: "belly") == "body_jaguar_sitting_belly")
        #expect(AssetNames.thumbnail("body_jaguar") == "thumb_body_jaguar")
    }

    @Test("A head needs line art, shading, one mask per region and a thumbnail")
    func headAssets() throws {
        let names = try CatalogFixture.sample().requiredAssetNames()
        let expected: Set = [
            "head_jaguar_line", "head_jaguar_shading", "head_jaguar_base", "head_jaguar_muzzle", "head_jaguar_ears",
            "thumb_head_jaguar",
        ]
        #expect(expected.isSubset(of: names))
        #expect(!names.contains("head_jaguar"), "parts have no plain image, only layers")
    }

    @Test("A body needs every layer in every pose, and one thumbnail")
    func bodyAssets() throws {
        let names = try CatalogFixture.sample().requiredAssetNames()
        for pose in ["standing", "sitting", "flying"] {
            let asset = "body_ave_\(pose)"
            for layer in ["line", "shading", "base", "belly", "legs"] {
                #expect(names.contains("\(asset)_\(layer)"), "\(asset)_\(layer)")
            }
        }
        #expect(names.contains("thumb_body_ave"))
        #expect(!names.contains("thumb_body_ave_standing"))
    }

    @Test("Other content: images named after IDs, scene and shine thumbnails")
    func otherContent() throws {
        let names = try CatalogFixture.sample().requiredAssetNames()
        for name in [
            "color_rosa_mexicano", "pattern_rayas", "sticker_cempasuchil", "avatar_xolo",
            "scene_ofrenda", "thumb_scene_ofrenda", "thumb_gold", "thumb_rainbow", "thumb_stars",
        ] {
            #expect(names.contains(name), "\(name)")
        }
        #expect(!names.contains("gold"), "shines are drawn in code")
    }

    @Test("The sample catalog needs exactly 75 images")
    func totalCount() throws {
        // Parts: head_jaguar 6, head_xolo 5, body_felino 3×6+1, body_ave 3×5+1, wings 5, tail 5 = 56.
        // Content: 5 colors + 2 patterns + 2 stickers + 3 avatars + 2 scenes × 2 + 3 shine thumbnails = 19.
        #expect(try CatalogFixture.sample().requiredAssetNames().count == 75)
    }
}
