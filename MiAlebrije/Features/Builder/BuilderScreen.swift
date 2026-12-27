import AlebrijeCore
import SwiftUI

/// Screen 4, ¡Arma tu Alebrije! (PDF §5 Screen 4, SPEC-builder §2.3): the first workshop step, where the child
/// picks a head, a body, wings and a tail.
///
/// From the top: the workshop top bar, the title with papel picado and calaveritas, the breathing preview of
/// the draft, the options carousel, the four category buttons, and "Siguiente →" (there is no "Anterior" on the
/// first step).
///
/// Tapping an option swaps that part through the draft (the core resets only that part's decoration), with a
/// sparkle poof over the preview, a pop and a medium haptic. "Sorpresa", the dice in the preview's corner just
/// above the carousel, swaps every part at once for a random creature that differs from the current one.
struct BuilderScreen: View {
    /// A category button: its slot, label, icon and color (PDF §5 Screen 4).
    private struct Category: Identifiable {
        let slot: PartSlot
        let titleKey: LocalizedStringKey
        let icon: String
        let color: ColorToken

        var id: PartSlot { slot }
    }

    /// Cabeza (marigold), Cuerpo (pink), Alas (purple), Cola (turquoise). The icons are SF Symbols until the
    /// illustrated ones arrive.
    private static let categories = [
        Category(slot: .head, titleKey: "category.head", icon: "face.smiling.inverse", color: .marigold),
        Category(slot: .body, titleKey: "category.body", icon: "pawprint.fill", color: .rosaMexicano),
        Category(slot: .wings, titleKey: "category.wings", icon: "bird.fill", color: .moradoJugar),
        Category(slot: .tail, titleKey: "category.tail", icon: "scribble.variable", color: .turquesa),
    ]

    @Environment(Router.self) private var router
    @Environment(\.catalog) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.soundPlayer) private var sound
    @Environment(\.hapticPlayer) private var haptics
    @State private var category: PartSlot = .head
    /// Set on each swap to replay the poof; cleared when it ends.
    @State private var poof: UUID?

    var body: some View {
        WorkshopFrame(
            onBack: nil, forward: .next, onForward: { router.next() },
            content: { draft in
                VStack(spacing: Metrics.itemSpacing) {
                    TitleBanner("builder.title", decorations: .calaveritas, identifier: "builder.title")
                        .layoutPriority(1)
                    preview(draft)
                    PartCarousel(
                        slot: category,
                        options: PartOption.options(for: category, in: catalog),
                        selectedID: draft.config.partID(for: category),
                        visibleCount: sizeClass == .regular ? 5 : 3,
                        onPick: { id in swap(category, to: id, in: draft) }
                    )
                    .id(category)
                    .layoutPriority(1)
                    categoryButtons
                        .layoutPriority(1)
                }
            })
    }

    /// The draft, breathing, with the poof over it. It takes the room the other rows leave, up to about 40% of
    /// the screen. VoiceOver reads its parts ("Alebrije: cabeza Jaguar, …"); UI tests find it by that label.
    private func preview(_ draft: AlebrijeDraft) -> some View {
        AlebrijeView(config: draft.config, pose: .standing, breathing: true)
            .overlay {
                if let poof {
                    SparklePoof().id(poof)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: Metrics.builderPreviewMaxHeight)
            .frame(maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                RoundLabeledButton(
                    "builder.surprise", icon: "dice.fill", color: .moradoJugar, identifier: "builder.surprise",
                    action: { surprise(draft) })
            }
            .task(id: poof) {
                guard poof != nil else { return }
                try? await Task.sleep(for: SparklePoof.duration)
                poof = nil
            }
    }

    private var categoryButtons: some View {
        HStack(spacing: Metrics.itemSpacing) {
            ForEach(Self.categories) { item in
                CategoryButton(
                    item.titleKey, icon: item.icon, color: item.color, isSelected: category == item.slot,
                    identifier: "builder.category.\(item.slot.rawValue)",
                    action: {
                        category = item.slot
                        haptics?.play(.select)
                    })
            }
        }
    }

    /// "Sorpresa": a random part in every slot, never the creature the child already has (when the catalog has
    /// anything else). Parts that come out the same keep their decoration.
    private func surprise(_ draft: AlebrijeDraft) {
        var random = SystemRandomNumberGenerator()
        let current = PartSelection(draft.config)
        let pick = PartSelection.surprise(from: catalog, current: current, using: &random)
        guard pick != current else { return }
        // Part swaps never throw; only a 31st sticker does.
        try? draft.apply(.replaceParts(pick))
        poof = UUID()
        sound?.play(.pop)
        haptics?.play(.select)
    }

    /// Swaps one part. Picking the part that's already there does nothing, so its decoration stays.
    private func swap(_ slot: PartSlot, to partID: String?, in draft: AlebrijeDraft) {
        guard partID != draft.config.partID(for: slot) else { return }
        // Part swaps never throw; only a 31st sticker does.
        try? draft.apply(.replacePart(slot, partID))
        poof = UUID()
        sound?.play(.pop)
        haptics?.play(.select)
    }
}
