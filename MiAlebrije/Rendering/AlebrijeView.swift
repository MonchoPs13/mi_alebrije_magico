import AlebrijeCore
import SwiftUI

/// Draws an alebrije from its recipe, the same way on every screen (PDF §6 "Rendering the alebrije").
///
/// ```swift
/// AlebrijeView(config: draft.config, pose: .sitting)
///     .frame(width: 300, height: 300)
/// ```
///
/// The view is square and draws the shared 1024 × 1024 artboard scaled to its size, transparent around the
/// creature. It resolves the config with the environment's catalog first, so a part that no longer exists falls
/// back to its slot's default instead of failing (PDF §7). Parts are placed by `CreatureLayout` (core) and drawn
/// in its draw order by ``PartView``; the whole creature is then flattened with `.drawingGroup()` (PDF §8).
///
/// VoiceOver reads it as one image named by its parts, "Alebrije: cabeza Jaguar, cuerpo Felino…". A screen can
/// replace that label, for example with the alebrije's name.
struct AlebrijeView: View {
    /// The design to draw.
    let config: AlebrijeConfig
    /// The pose to draw it in.
    let pose: Pose
    /// Whether shine effects move. Off for thumbnails and photos; Reduce Motion turns it off too.
    var animated = true
    /// Whether the creature "breathes" while idle (PDF §5 Screens 1 and 4). Off by default.
    var breathing = false
    /// Whether stickers are drawn.
    var showsStickers = true
    /// What VoiceOver reads after the label, such as Screen 5's decoration summary. `nil` for nothing.
    var accessibilityValue: String?
    /// VoiceOver custom actions on the drawing, such as Screen 5's "Pintar cabeza, hocico".
    var customActions: [AlebrijeAction] = []

    @Environment(\.catalog) private var catalog

    var body: some View {
        let alebrije = catalog.resolve(config)
        let layout = CreatureLayout(alebrije, pose: pose)
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack(alignment: .topLeading) {
                ForEach(layout.drawOrder, id: \.self) { slot in
                    if let part = alebrije.part(for: slot), let transform = layout.transform(for: slot) {
                        partView(part, slot: slot, alebrije: alebrije)
                            .frame(width: side, height: side)
                            .transformEffect(transform.cgAffineTransform(side: side))
                    }
                }
            }
            .frame(width: side, height: side, alignment: .topLeading)
            .drawingGroup()
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .modifier(BreathingIf(isOn: breathing))
        // VoiceOver and UI tests see a plain labeled square laid over the drawing instead of the parts.
        .accessibilityHidden(true)
        .overlay {
            Color.clear
                .accessibilityElement()
                .accessibilityLabel(Text(Self.accessibilityLabel(for: alebrije)))
                .accessibilityValue(Text(accessibilityValue ?? ""))
                .accessibilityAddTraits(.isImage)
                .accessibilityActions {
                    ForEach(customActions) { action in
                        Button(action.name, action: action.perform)
                    }
                }
        }
    }

    private func partView(_ part: PartDefinition, slot: PartSlot, alebrije: ResolvedAlebrije) -> PartView {
        var styles: [String: RegionStyle] = [:]
        for (key, style) in alebrije.config.regions where key.part == slot {
            styles[key.region] = style
        }
        let stickers = showsStickers ? alebrije.config.stickers.filter { $0.part == slot } : []
        return PartView(
            part: part, pose: pose, styles: styles, stickers: stickers, bodyPart: alebrije.body, catalog: catalog,
            animated: animated)
    }

    /// "Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón", or "…sin alas…".
    /// - Parameter alebrije: The resolved design.
    /// - Returns: The spoken label.
    static func accessibilityLabel(for alebrije: ResolvedAlebrije) -> String {
        let head = localized(alebrije.head.nameKey)
        let body = localized(alebrije.body.nameKey)
        let tail = localized(alebrije.tail.nameKey)
        if let wings = alebrije.wings {
            return String(format: localized("a11y.alebrije"), head, body, localized(wings.nameKey), tail)
        }
        return String(format: localized("a11y.alebrijeNoWings"), head, body, tail)
    }

    private static func localized(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}

/// Applies the design system's breathing only when asked.
private struct BreathingIf: ViewModifier {
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.breathing()
        } else {
            content
        }
    }
}

/// A VoiceOver custom action on an ``AlebrijeView``.
struct AlebrijeAction: Identifiable {
    /// What VoiceOver reads; unique among one view's actions.
    let name: String
    /// What the action does.
    let perform: () -> Void

    var id: String { name }
}

#Preview("Three poses") {
    let config = AlebrijeConfig(
        headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon",
        regions: [
            RegionKey(part: .body, region: "base"): RegionStyle(colorID: "color_turquesa"),
            RegionKey(part: .body, region: "belly"): RegionStyle(
                colorID: "color_amarillo", patternID: "pattern_puntos", patternColorID: "color_rosa_mexicano"),
            RegionKey(part: .head, region: "base"): RegionStyle(colorID: "color_naranja_cempasuchil", shineID: "gold"),
            RegionKey(part: .wings, region: "base"): RegionStyle(colorID: "color_morado", shineID: "stars"),
            RegionKey(part: .tail, region: "base"): RegionStyle(shineID: "rainbow"),
        ],
        stickers: [Sticker(stickerID: "sticker_cempasuchil", part: .body, position: NormalizedPoint(x: 0.47, y: 0.6))]
    )
    HStack {
        ForEach(Pose.allCases, id: \.self) { pose in
            AlebrijeView(config: config, pose: pose)
        }
    }
}
