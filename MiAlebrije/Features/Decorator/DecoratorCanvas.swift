import AlebrijeCore
import SwiftUI

/// Screen 5's canvas: the creature De pie, painted where the child taps (PDF §5 Screen 5 "Interaction model",
/// §6 "On tap", SPEC-decorator §2.4).
///
/// A tap finds the region under the finger (`RegionHitTester`) and applies the active tool through
/// `AlebrijeDraft.apply`, so every change can be undone:
/// - **Pintar** fills the region, with a ``PaintSplash``, the `splash` sound and a light haptic;
/// - **Patrones** draws the picked pattern in the last paint ("Sin patrón" removes it), with `splash`;
/// - **Brillo** turns the picked shine on or off, with `sparkle`.
///
/// Empty space, a bare outline, and any tap while Flores is active do nothing. The masks are built away from the
/// main thread when the screen appears or a part changes, so the first tap doesn't wait for them.
///
/// Stickers (SPEC-decorator §2.5) are drawn here as ``StickerView``s on top of the creature, not inside
/// `AlebrijeView`, so a finger can move them. A sticker dragged from the tray and dropped on the creature lands on
/// the part under the drop; dropped off it, nothing changes and it flies back. While a placed sticker is dragged,
/// the ``StickerTrash`` shows at the bottom-left corner; dropping the sticker there removes it.
///
/// VoiceOver reads the creature ("Alebrije: cabeza Jaguar, …") and, as its value, a summary of the decoration
/// ("3 partes decoradas, 2 flores"). UI tests find it as `decorator.canvas` and tap fractions of its frame, which
/// is exactly the artboard.
struct DecoratorCanvas: View {
    /// The draft being decorated.
    let draft: AlebrijeDraft
    /// The active tool and picks.
    let model: DecoratorModel

    /// A splash playing at a point.
    private struct Splash: Equatable {
        let id = UUID()
        let location: CGPoint
        let color: Color
    }

    /// The parts that decide which masks a tap needs; the masks are prepared again when they change.
    private struct PartsKey: Equatable {
        let headID: String
        let bodyID: String
        let wingsID: String?
        let tailID: String
    }

    /// The pose Screen 5 draws.
    private static let pose = Pose.standing
    /// A splash's size, as a fraction of the canvas's side.
    private static let splashSize: CGFloat = 0.35

    @Environment(\.catalog) private var catalog
    @Environment(\.soundPlayer) private var sound
    @Environment(\.hapticPlayer) private var haptics
    @State private var side: CGFloat = 0
    @State private var splash: Splash?
    /// The center of the placed sticker being dragged, in points; `nil` when none is.
    @State private var draggedCenter: CGPoint?

    var body: some View {
        let config = draft.config
        let alebrije = catalog.resolve(config)
        // No identifier on the drawing: see `AlebrijeView`. The drawing has no element of its own; the canvas's
        // only element is the plain layer that takes taps, exactly the size of the artboard, so a tap's location
        // is a fraction of it and UI tests can tap fractions of its frame. The layer sits beside the drawing in a
        // square stack, not in an overlay on it: anything laid over `AlebrijeView` got a frame spanning the parts'
        // moved squares, which put UI-test taps in the wrong place.
        ZStack {
            AlebrijeView(config: config, pose: Self.pose, showsStickers: false, isAccessibilityElement: false)
            touchLayer(config: config, alebrije: alebrije)
        }
        .aspectRatio(1, contentMode: .fit)
        .overlay(alignment: .topLeading) { stickers(alebrije) }
        .overlay(alignment: .bottomLeading) {
            if let draggedCenter {
                StickerTrash(isOpen: isOverTrash(draggedCenter))
            }
        }
        // On the whole canvas, placed stickers included, so a drop on top of one still lands.
        .dropDestination(for: String.self) { items, location in
            drop(items.first, at: location, alebrije: alebrije)
        }
        .overlay {
            if let splash {
                PaintSplash(color: splash.color)
                    .id(splash.id)
                    .frame(width: side * Self.splashSize, height: side * Self.splashSize)
                    .position(splash.location)
            }
        }
        .task(
            id: PartsKey(
                headID: config.headID, bodyID: config.bodyID, wingsID: config.wingsID, tailID: config.tailID)
        ) {
            await MaskCache.shared.prepare(for: alebrije, pose: Self.pose)
        }
        .task(id: splash?.id) {
            // Take the splash away once it has played, so its timeline stops redrawing.
            guard splash != nil else { return }
            do {
                try await Task.sleep(for: PaintSplash.duration)
                splash = nil
            } catch {
                // A newer splash replaced this one; it clears itself.
            }
        }
    }

    /// The clear square that takes taps and is the canvas's accessibility element: the creature's label, the
    /// decoration summary as its value, and one action per region for the active tool.
    /// - Parameters:
    ///   - config: The design being decorated.
    ///   - alebrije: The same design, resolved.
    /// - Returns: The layer.
    private func touchLayer(config: AlebrijeConfig, alebrije: ResolvedAlebrije) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                side = $0
            }
            .onTapGesture(coordinateSpace: .local) { location in tap(at: location, alebrije: alebrije) }
            .accessibilityElement()
            .accessibilityLabel(Text(AlebrijeView.accessibilityLabel(for: alebrije)))
            .accessibilityValue(Text(Self.summary(of: config)))
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("decorator.canvas")
            .accessibilityActions {
                ForEach(DecoratorAccessibility.regionActions(for: model.tool, on: alebrije)) { action in
                    Button(action.name) { decorate(action.region, splashAt: nil) }
                }
            }
    }

    /// The placed stickers, later ones on top, each where its part puts it on the canvas.
    private func stickers(_ alebrije: ResolvedAlebrije) -> some View {
        let canvas = StickerCanvas(alebrije)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(draft.config.stickers.enumerated()), id: \.element.id) { index, sticker in
                if let placement = canvas.placement(of: sticker) {
                    StickerView(
                        sticker: sticker, placement: placement, canvas: canvas, side: side,
                        label: DecoratorAccessibility.stickerLabel(sticker),
                        identifier: "decorator.sticker.\(index)",
                        onMove: { draggedCenter = $0 },
                        onEnd: { finish(sticker, at: $0, alebrije: alebrije) },
                        onAction: { perform($0, on: sticker, at: placement, canvas: canvas) })
                }
            }
        }
        .frame(width: side, height: side, alignment: .topLeading)
    }

    /// A placed sticker's VoiceOver action: bigger, smaller, turned (one undo step each), or removed.
    private func perform(
        _ action: DecoratorAccessibility.StickerAction, on sticker: Sticker, at placement: CanvasPlacement,
        canvas: StickerCanvas
    ) {
        if action == .remove {
            try? draft.apply(.removeSticker(sticker.id))
            sound?.play(.pop)
            return
        }
        let changed = canvas.adjusted(
            placement, part: sticker.part, translation: NormalizedPoint(x: 0, y: 0),
            magnification: action.magnification, angle: action.angle)
        if let updated = canvas.sticker(changed, on: sticker.part, id: sticker.id, stickerID: sticker.stickerID) {
            try? draft.apply(.updateSticker(updated))
        }
    }

    /// The trash's square at the canvas's bottom-left corner, in points.
    private var trashFrame: CGRect {
        CGRect(
            x: 0, y: side - Metrics.secondaryButtonSize, width: Metrics.secondaryButtonSize,
            height: Metrics.secondaryButtonSize)
    }

    /// Whether a dragged sticker's center is over the trash, with a finger's width to spare.
    private func isOverTrash(_ center: CGPoint) -> Bool {
        trashFrame.insetBy(dx: -Metrics.itemSpacing, dy: -Metrics.itemSpacing).contains(center)
    }

    /// A placed sticker's gesture ended: into the trash, onto a part (one undo step), or back where it was.
    private func finish(_ sticker: Sticker, at placement: CanvasPlacement, alebrije: ResolvedAlebrije) {
        if isOverTrash(placement.center.cgPoint(side: side)) {
            try? draft.apply(.removeSticker(sticker.id))
            sound?.play(.pop)
            haptics?.play(.tap)
        } else if let moved = StickerPlacement.moved(sticker, to: placement, on: alebrije) {
            // Moving a sticker never throws; only a 31st new one does.
            try? draft.apply(.updateSticker(moved))
        }
    }

    /// A sticker dragged from the tray was let go over the canvas.
    /// - Returns: Whether it was placed; when it wasn't, the system flies it back to the tray.
    private func drop(_ stickerID: String?, at location: CGPoint, alebrije: ResolvedAlebrije) -> Bool {
        guard
            side > 0, let stickerID, catalog.stickers.contains(where: { $0.id == stickerID }),
            let sticker = StickerPlacement.dropped(
                stickerID, at: NormalizedPoint(location, side: side), on: alebrije)
        else { return false }
        guard model.add(sticker, to: draft) else { return false }
        sound?.play(.stamp)
        haptics?.play(.tap)
        return true
    }

    /// Finds the region under a tap and decorates it; empty space and bare outlines do nothing.
    /// - Parameters:
    ///   - location: The tap, in the canvas's coordinates.
    ///   - alebrije: The resolved design on the canvas.
    private func tap(at location: CGPoint, alebrije: ResolvedAlebrije) {
        guard let region = RegionHitTester.region(at: location, side: side, in: alebrije, pose: Self.pose) else {
            return
        }
        decorate(region, splashAt: location)
    }

    /// Applies the active tool to a region, from a tap or a VoiceOver action.
    /// - Parameters:
    ///   - region: The region.
    ///   - location: Where a paint splash plays, in the canvas's coordinates; `nil` for none.
    private func decorate(_ region: RegionKey, splashAt location: CGPoint?) {
        guard let change = DecorationRules.change(for: model.tool, selection: model.selection, region: region) else {
            return
        }
        // Fills, patterns and shines never throw; only a 31st sticker does.
        try? draft.apply(change)
        switch model.tool {
        case .paint:
            let color = catalog.color(model.selection.colorID).map { Color.content($0.rgba) } ?? .unpainted
            if let location {
                splash = Splash(location: location, color: color)
            }
            sound?.play(.splash)
            haptics?.play(.tap)
        case .patterns:
            sound?.play(.splash)
            haptics?.play(.tap)
        case .shine:
            sound?.play(.sparkle)
            haptics?.play(.tap)
        case .stickers:
            break
        }
    }

    /// The canvas's VoiceOver value: "Sin decorar", or "3 partes decoradas, 2 flores".
    /// - Parameter config: The design.
    /// - Returns: The spoken summary.
    static func summary(of config: AlebrijeConfig) -> String {
        let regions = DecorationRules.decoratedRegionCount(config)
        let stickers = config.stickers.count
        guard regions > 0 || stickers > 0 else { return localized("a11y.noDecoration") }
        var parts: [String] = []
        if regions > 0 {
            parts.append(String.localizedStringWithFormat(localized("a11y.decoratedRegions"), regions))
        }
        if stickers > 0 {
            parts.append(String.localizedStringWithFormat(localized("a11y.stickerCount"), stickers))
        }
        return parts.joined(separator: ", ")
    }

    private static func localized(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}
