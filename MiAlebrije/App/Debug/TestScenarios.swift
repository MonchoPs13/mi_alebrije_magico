#if DEBUG
    import AlebrijeCore
    import Foundation

    /// A ready-made set of saved data for UI tests and screenshots (SPEC-profiles-gallery §5), so each test
    /// starts where it needs to instead of tapping through the app on the slow cloud Mac.
    ///
    /// Launch with `-UITestScenario <name>`: the app then uses an in-memory store and a temporary image folder,
    /// so nothing touches a developer's real data. Debug builds only.
    enum TestScenario: String, CaseIterable {
        /// No profiles: the app opens on "¡Crea tu perfil!".
        case empty
        /// One profile, Xóchitl, with no alebrijes.
        case oneProfile
        /// Six profiles, the most allowed: "+ Nuevo perfil" is hidden.
        case sixProfiles
        /// Xóchitl with five alebrijes, newest first: Luzbel, Pancho, Coco, Tita, Nube.
        case gallery
        /// Xóchitl with 100 alebrijes, for scrolling (PDF §5 Screen 3: smooth with 100).
        case hundred

        /// Profile names, the first one used most recently.
        static let profileNames = ["Xóchitl", "Mateo", "Sofía", "Diego", "Valentina", "Emilio"]
        /// The first alebrijes' names, newest first.
        static let alebrijeNames = ["Luzbel", "Pancho", "Coco", "Tita", "Nube"]
        private static let avatars = ["avatar_xolo", "avatar_cempasuchil", "avatar_calaverita"]

        /// How many profiles it seeds.
        var profileCount: Int {
            switch self {
            case .empty: 0
            case .oneProfile, .gallery, .hundred: 1
            case .sixProfiles: ProfileRules.maxProfiles
            }
        }

        /// How many alebrijes the first profile gets.
        var alebrijeCount: Int {
            switch self {
            case .empty, .oneProfile, .sixProfiles: 0
            case .gallery: Self.alebrijeNames.count
            case .hundred: 100
            }
        }

        /// Fills an empty library. Each profile and alebrije is a minute older than the one before, so the
        /// order on screen is known.
        /// - Parameters:
        ///   - library: An empty library.
        ///   - catalog: Draws the thumbnails.
        ///   - now: The newest time.
        /// - Throws: When a profile, a thumbnail or a save fails.
        @MainActor
        func seed(_ library: Library, catalog: Catalog, now: Date = .now) async throws {
            var profiles: [Profile] = []
            for index in 0..<profileCount {
                let profile = try library.createProfile(
                    name: Self.profileNames[index], avatarID: Self.avatars[index % Self.avatars.count],
                    now: now.addingTimeInterval(TimeInterval(-60 * index)))
                profiles.append(profile)
            }
            guard alebrijeCount > 0, let owner = profiles.first else { return }
            let designs = Self.designs
            var thumbnails: [Data] = []
            for design in designs {
                thumbnails.append(try ImageEncoding.png(ImageExporter.thumbnail(for: design, catalog: catalog)))
            }
            for index in 0..<alebrijeCount {
                let name = index < Self.alebrijeNames.count ? Self.alebrijeNames[index] : "Alebrije \(index + 1)"
                try await library.saveAlebrije(
                    id: UUID(), config: designs[index % designs.count], name: name,
                    thumbnailPNG: thumbnails[index % thumbnails.count], owner: owner,
                    now: now.addingTimeInterval(TimeInterval(-60 * index)))
            }
        }

        /// Five different-looking designs.
        private static var designs: [AlebrijeConfig] {
            let looks: [(head: String, body: String, wings: String?, belly: String)] = [
                ("head_jaguar", "body_felino", "wings_monarca", "color_turquesa"),
                ("head_xolo", "body_ave", "wings_monarca", "color_rosa_mexicano"),
                ("head_jaguar", "body_ave", nil, "color_amarillo"),
                ("head_xolo", "body_felino", nil, "color_morado"),
                ("head_jaguar", "body_felino", "wings_monarca", "color_naranja_cempasuchil"),
            ]
            return looks.map { look in
                var config = AlebrijeConfig(
                    headID: look.head, bodyID: look.body, wingsID: look.wings, tailID: "tail_dragon")
                config.regions[RegionKey(part: .body, region: "belly")] = RegionStyle(colorID: look.belly)
                return config
            }
        }
    }
#endif
