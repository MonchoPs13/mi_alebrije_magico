/// Checks a decoded `catalog.json` against the catalog rules. Pure: returns every issue it finds.
///
/// Error-level rules guarantee that a ``Catalog`` can always resolve a design: every slot has a default
/// part, every body has all three poses with anchors, every attached part has an attach point.
enum CatalogValidator {
    /// Expected item counts from the PDF §9 content list. Different counts are warnings, so placeholder
    /// catalogs (PDF §13, M0) stay valid.
    static let expectedCounts: [(name: String, count: Int)] = [
        ("heads", 8), ("bodies", 6), ("wings", 5), ("tails", 6), ("colors", 12), ("patterns", 8),
        ("shines", 3), ("stickers", 12), ("scenes", 4), ("avatars", 3), ("facts", 20),
    ]

    /// Fewest random names the PDF asks for (§9 "Random names").
    static let minimumRandomNames = 30

    /// Longest alebrije name (PDF §5 Screen 6), which random names must respect.
    static let maximumNameLength = 15

    static func issues(in file: CatalogFile) -> [CatalogIssue] {
        var issues: [CatalogIssue] = []
        func error(_ path: String, _ message: String) { issues.append(CatalogIssue(.error, at: path, message)) }
        func warning(_ path: String, _ message: String) { issues.append(CatalogIssue(.warning, at: path, message)) }

        if file.schemaVersion != Catalog.supportedSchemaVersion {
            error(
                "schemaVersion",
                "unsupported version \(file.schemaVersion); this app reads version \(Catalog.supportedSchemaVersion)")
        }

        checkIDs(file, error: error)
        checkDefaults(file, error: error)
        for part in file.parts {
            checkPart(part, error: error, warning: warning)
        }
        for color in file.colors where RGBA(hex: color.hex) == nil {
            error("colors[\(color.id)].hex", "'\(color.hex)' isn't a color; use #RRGGBB or #RRGGBBAA")
        }
        for shine in file.shines where !ShineDefinition.builtInIDs.contains(shine.id) {
            error(
                "shines[\(shine.id)]",
                "unknown shine; the renderer draws only \(ShineDefinition.builtInIDs.sorted().joined(separator: ", "))"
            )
        }
        checkContentLists(file, error: error, warning: warning)
        return issues
    }

    private static func checkIDs(_ file: CatalogFile, error: (String, String) -> Void) {
        let entries: [(path: String, id: String)] =
            file.parts.map { ("parts", $0.id) } + file.colors.map { ("colors", $0.id) }
            + file.patterns.map { ("patterns", $0.id) } + file.shines.map { ("shines", $0.id) }
            + file.stickers.map { ("stickers", $0.id) } + file.scenes.map { ("scenes", $0.id) }
            + file.avatars.map { ("avatars", $0.id) }
        var seen = Set<String>()
        for entry in entries {
            let path = "\(entry.path)[\(entry.id)]"
            if !isAssetSafe(entry.id) {
                error(
                    path,
                    "IDs may use only lowercase letters a–z, digits and underscores, because files are named after them"
                )
            }
            if !seen.insert(entry.id).inserted {
                error(path, "duplicate ID; every ID must be unique across the whole catalog")
            }
        }
    }

    private static func checkDefaults(_ file: CatalogFile, error: (String, String) -> Void) {
        for slot in PartSlot.allCases {
            let path = "defaults.\(slot.rawValue)"
            guard let id = file.defaults[slot] else {
                error(path, "missing; every slot needs a default part for new alebrijes")
                continue
            }
            guard let part = file.parts.first(where: { $0.id == id }) else {
                error(path, "'\(id)' isn't a part in this catalog")
                continue
            }
            if part.slot != slot {
                error(path, "'\(id)' is a \(part.slot.rawValue), not a \(slot.rawValue)")
            }
        }
    }

    private static func checkPart(
        _ part: PartDefinition,
        error: (String, String) -> Void,
        warning: (String, String) -> Void
    ) {
        let path = "parts[\(part.id)]"
        if !(1...4).contains(part.regions.count) {
            error("\(path).regions", "needs 1 to 4 paintable regions, found \(part.regions.count)")
        }
        var seenRegions = Set<String>()
        for region in part.regions {
            if region.isEmpty || region.contains(".") || !isAssetSafe(region) {
                error(
                    "\(path).regions",
                    "'\(region)' isn't a valid region name: use lowercase letters, digits and underscores")
            }
            if !seenRegions.insert(region).inserted {
                error("\(path).regions", "'\(region)' is listed twice")
            }
        }

        if part.slot == .body {
            checkBody(part, path: path, error: error)
        } else {
            if let attach = part.attach {
                if !attach.isOnArtboard { error("\(path).attach", "must be within 0…1") }
            } else {
                error("\(path).attach", "missing; heads, wings and tails need an attach point")
            }
            if let pivot = part.pivot, !pivot.isOnArtboard {
                error("\(path).pivot", "must be within 0…1")
            }
            if part.pivot != nil && part.slot == .head {
                warning("\(path).pivot", "heads don't flap or sway, so the pivot is ignored")
            }
            if part.variants != nil { error("\(path).variants", "only bodies have pose variants") }
            if part.zOrder != nil { error("\(path).zOrder", "only bodies set the drawing order") }
        }
    }

    private static func checkBody(_ part: PartDefinition, path: String, error: (String, String) -> Void) {
        if part.attach != nil { error("\(path).attach", "bodies are the root and don't attach to anything") }
        if part.pivot != nil { error("\(path).pivot", "bodies don't have a pivot") }
        if let zOrder = part.zOrder, zOrder.count != 4 || Set(zOrder) != Set(PartSlot.allCases) {
            error("\(path).zOrder", "must list head, body, wings and tail exactly once each")
        }
        guard let variants = part.variants else {
            error("\(path).variants", "missing; bodies need standing, sitting and flying variants")
            return
        }
        for pose in Pose.allCases {
            let posePath = "\(path).variants.\(pose.rawValue)"
            guard let variant = variants[pose] else {
                error(posePath, "missing; every body needs all three poses")
                continue
            }
            if variant.asset.isEmpty || !isAssetSafe(variant.asset) {
                error("\(posePath).asset", "'\(variant.asset)' isn't a valid asset name")
            }
            for slot in [PartSlot.head, .wings, .tail] {
                guard let anchor = variant.anchors[slot] else {
                    error("\(posePath).anchors.\(slot.rawValue)", "missing")
                    continue
                }
                if !anchor.isOnArtboard { error("\(posePath).anchors.\(slot.rawValue)", "must be within 0…1") }
            }
            if variant.anchors[.body] != nil {
                error("\(posePath).anchors.body", "the body doesn't attach to itself")
            }
            if variant.attachments[.body] != nil {
                error("\(posePath).attachments.body", "the body can't be adjusted relative to itself")
            }
            if variant.decalTransform.inverted() == nil {
                error("\(posePath).decalTransform", "collapses the artboard; it must be invertible")
            }
        }
    }

    private static func checkContentLists(
        _ file: CatalogFile,
        error: (String, String) -> Void,
        warning: (String, String) -> Void
    ) {
        for slot in PartSlot.allCases where !file.parts.contains(where: { $0.slot == slot }) {
            error("parts", "no \(slot.rawValue) parts; every slot needs at least one")
        }
        let required: [(String, Bool)] = [
            ("colors", file.colors.isEmpty), ("scenes", file.scenes.isEmpty), ("avatars", file.avatars.isEmpty),
            ("facts", file.facts.isEmpty), ("randomNames", file.randomNames.isEmpty),
        ]
        for (name, isEmpty) in required where isEmpty {
            error(name, "must not be empty")
        }
        for (index, fact) in file.facts.enumerated() where fact.trimmingCharacters(in: .whitespaces).isEmpty {
            error("facts[\(index)]", "empty fact key")
        }
        for (index, name) in file.randomNames.enumerated()
        where name.trimmingCharacters(in: .whitespaces).isEmpty || name.count > maximumNameLength {
            error("randomNames[\(index)]", "'\(name)' must have 1 to \(maximumNameLength) characters")
        }

        let actual: [String: Int] = [
            "heads": file.parts.filter { $0.slot == .head }.count,
            "bodies": file.parts.filter { $0.slot == .body }.count,
            "wings": file.parts.filter { $0.slot == .wings }.count,
            "tails": file.parts.filter { $0.slot == .tail }.count,
            "colors": file.colors.count, "patterns": file.patterns.count, "shines": file.shines.count,
            "stickers": file.stickers.count, "scenes": file.scenes.count, "avatars": file.avatars.count,
            "facts": file.facts.count,
        ]
        for (name, expected) in expectedCounts where actual[name] != expected {
            warning(name, "has \(actual[name] ?? 0), the PDF §9 content list has \(expected)")
        }
        if file.randomNames.count < minimumRandomNames {
            warning("randomNames", "has \(file.randomNames.count), the PDF §9 asks for at least \(minimumRandomNames)")
        }
    }

    private static func isAssetSafe(_ name: String) -> Bool {
        !name.isEmpty
            && name.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "_" }
    }
}
