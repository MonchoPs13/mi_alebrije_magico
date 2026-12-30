import Foundation

/// The four tools of Screen 5 (PDF §5 Screen 5 "Interaction model").
public enum DecorationTool: String, CaseIterable, Hashable, Sendable {
    /// Pintar: fill a region with a paint color. The default tool.
    case paint
    /// Patrones: draw a pattern over a region's fill.
    case patterns
    /// Brillo: turn a shine effect on or off for a region.
    case shine
    /// Flores: stickers, which are dragged rather than tapped onto regions.
    case stickers
}

/// What the child has picked in each tool's tray. Each tool keeps its own pick when the child switches tools.
public struct DecorationSelection: Hashable, Sendable {
    /// The last paint chosen. Pintar fills with it and Patrones draws in it (PDF §5 Screen 5).
    public var colorID: String
    /// The pattern, or `nil` for "Sin patrón".
    public var patternID: String?
    /// The shine, or `nil` when the catalog has none.
    public var shineID: String?
    /// The sticker, or `nil` when the catalog has none.
    public var stickerID: String?

    /// Creates a selection.
    /// - Parameters:
    ///   - colorID: The last paint chosen.
    ///   - patternID: The pattern, or `nil` for "Sin patrón".
    ///   - shineID: The shine.
    ///   - stickerID: The sticker.
    public init(colorID: String, patternID: String?, shineID: String?, stickerID: String?) {
        self.colorID = colorID
        self.patternID = patternID
        self.shineID = shineID
        self.stickerID = stickerID
    }

    /// The selection Screen 5 opens with: the first item of each list, so the first tap always does something
    /// (SPEC-decorator §2.4, open question 3). Fails when the catalog has no paint colors.
    /// - Parameter catalog: The content catalog.
    public init?(firstOf catalog: Catalog) {
        guard let color = catalog.colors.first else { return nil }
        self.init(
            colorID: color.id,
            patternID: catalog.patterns.first?.id,
            shineID: catalog.shines.first?.id,
            stickerID: catalog.stickers.first?.id
        )
    }
}

/// The rules behind a tap on Screen 5 that aren't drawing (PDF §5 Screen 5).
public enum DecorationRules {
    /// What a tap on a region does with the active tool.
    ///
    /// ```swift
    /// DecorationRules.change(for: .paint, selection: picks, region: belly)  // .fill(belly, colorID: "color_turquesa")
    /// ```
    /// - Parameters:
    ///   - tool: The active tool.
    ///   - selection: What the child has picked.
    ///   - region: The region under the finger.
    /// - Returns: The change to apply, or `nil` when the tool doesn't act on taps (Flores) or has nothing
    ///   picked.
    public static func change(
        for tool: DecorationTool,
        selection: DecorationSelection,
        region: RegionKey
    ) -> DraftChange? {
        switch tool {
        case .paint:
            .fill(region, colorID: selection.colorID)
        case .patterns:
            .pattern(region, patternID: selection.patternID, colorID: selection.colorID)
        case .shine:
            selection.shineID.map { .shine(region, shineID: $0) }
        case .stickers:
            nil
        }
    }

    /// Whether a design has any decoration: paint, a pattern, a shine or a sticker. "Siguiente →" hints
    /// "¡Dale color a tu alebrije!" once when it has none (PDF §5 Screen 5 "Behavior").
    /// - Parameter config: The design.
    /// - Returns: `true` when something has been decorated.
    public static func hasDecoration(_ config: AlebrijeConfig) -> Bool {
        config.regions.values.contains { !$0.isEmpty } || !config.stickers.isEmpty
    }

    /// How many regions have paint, a pattern or a shine. The Screen 5 canvas reads it to VoiceOver as part of
    /// its summary ("3 partes decoradas, 2 flores", SPEC-decorator §2.7).
    /// - Parameter config: The design.
    /// - Returns: The number of decorated regions; stickers aren't counted.
    public static func decoratedRegionCount(_ config: AlebrijeConfig) -> Int {
        config.regions.values.filter { !$0.isEmpty }.count
    }

    /// Where a tapped sticker lands: the center of the body's drawing, on the body (PDF §5 Screen 5: "tap it
    /// to drop it at the creature's center").
    /// - Parameter bodyBounds: The box around the body's line art (`AlphaMask.visibleBounds()`), or `nil` when
    ///   it isn't known.
    /// - Returns: The point on the body's artboard; the artboard's center without a box.
    public static func dropPoint(bodyBounds: MaskBounds?) -> NormalizedPoint {
        guard let bounds = bodyBounds else { return NormalizedPoint(x: 0.5, y: 0.5) }
        return NormalizedPoint(x: bounds.midX, y: bounds.midY)
    }
}
