import AlebrijeCore
import SwiftUI

/// One choice in the Screen 4 carousel: a part, or "Sin alas" for the wings (PDF §5 Screen 4).
struct PartOption: Identifiable, Hashable {
    /// The part's catalog ID, or `nil` for "Sin alas".
    let partID: String?

    /// The ID SwiftUI and the UI tests use: the part ID, or `none`.
    var id: String { partID ?? "none" }

    /// The options of a category, in catalog order; the wings end with "Sin alas".
    /// - Parameters:
    ///   - slot: The category.
    ///   - catalog: Where the parts come from.
    /// - Returns: The options.
    static func options(for slot: PartSlot, in catalog: Catalog) -> [PartOption] {
        let parts = catalog.parts(in: slot).map { PartOption(partID: $0.id) }
        return slot == .wings ? parts + [PartOption(partID: nil)] : parts
    }
}

/// Screen 4's options carousel (PDF §5 Screen 4, SPEC-builder §2.3): the shared `OptionTray` with a card per
/// part, showing `visibleCount` options at a time (2 on iPhone, 5 on iPad).
///
/// ```swift
/// PartCarousel(slot: .head, options: options, selectedID: draft.config.headID, visibleCount: 2) { id in
///     swap(.head, to: id)
/// }
/// .id(slot)
/// ```
///
/// Give it `.id(slot)` so a new category gets a fresh tray (see `OptionTray`).
struct PartCarousel: View {
    private let slot: PartSlot
    private let options: [PartOption]
    private let selectedID: String?
    private let visibleCount: Int
    private let onPick: (String?) -> Void

    /// Creates the carousel.
    /// - Parameters:
    ///   - slot: The category shown.
    ///   - options: Its options.
    ///   - selectedID: The part the draft has in that slot, or `nil` for "Sin alas".
    ///   - visibleCount: How many options fit at once.
    ///   - onPick: Called with the tapped option's part ID.
    init(
        slot: PartSlot,
        options: [PartOption],
        selectedID: String?,
        visibleCount: Int,
        onPick: @escaping (String?) -> Void
    ) {
        self.slot = slot
        self.options = options
        self.selectedID = selectedID
        self.visibleCount = visibleCount
        self.onPick = onPick
    }

    var body: some View {
        OptionTray(
            items: options,
            selectedIndex: options.firstIndex { $0.partID == selectedID },
            visibleCount: visibleCount,
            identifier: "builder"
        ) { option in
            PartOptionCard(option: option, isSelected: option.partID == selectedID) {
                onPick(option.partID)
            }
        }
    }
}

/// A square card in the carousel: the part drawn in white line art with its name under it. The selected one
/// has a marigold ring and a check mark, and reads as selected.
private struct PartOptionCard: View {
    let option: PartOption
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.catalog) private var catalog

    var body: some View {
        Button(action: action) {
            // The name may use the card's whole width (captions never shrink below 17 pt), so only the drawing
            // and the bottom edge are inset.
            VStack(spacing: Metrics.itemSpacing / 3) {
                drawing
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: Metrics.partCardDrawingMaxHeight)
                    .padding([.top, .horizontal], Metrics.tileInset)
                Text(nameKey)
                    .alebrijeFont(.caption)
                    .foregroundStyle(Color.token(.crema))
                    .lineLimit(1)
                    .padding(.bottom, Metrics.tileInset)
            }
            .background(
                RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                    .fill(Color.token(.bgNight))
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                        .strokeBorder(Color.token(.marigold), lineWidth: Metrics.selectionRingWidth)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .alebrijeFont(.body)
                        .foregroundStyle(Color.token(.marigold), Color.token(.bgNightDeep))
                        .padding(Metrics.tileInset)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(nameKey))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("builder.option.\(option.id)")
    }

    private var nameKey: LocalizedStringKey {
        guard let id = option.partID, let part = catalog.part(id) else { return "builder.noWings" }
        return LocalizedStringKey(part.nameKey)
    }

    /// The part alone, white, zoomed to fill the card; the body in its standing pose. "Sin alas" is a crossed
    /// circle.
    @ViewBuilder private var drawing: some View {
        if let id = option.partID, let part = catalog.part(id) {
            ZoomedPart(part: part, catalog: catalog)
        } else {
            Image(systemName: "xmark.circle")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color.token(.crema))
                .padding(Metrics.itemSpacing)
                .accessibilityHidden(true)
        }
    }
}

/// One part drawn live by `PartView`, enlarged so the part fills its square. Parts sit somewhere on the shared
/// artboard, so drawn as they are a head is a small shape in one corner. The box around the part comes from its
/// line-art mask (`MaskCache`), and the part is drawn at the larger size (not scaled up afterwards), so it stays
/// sharp.
private struct ZoomedPart: View {
    let part: PartDefinition
    let catalog: Catalog

    /// The share of the square the part's longer side takes.
    private static let fill = 0.85
    /// The most a part is enlarged.
    private static let maximumZoom = 4.0

    var body: some View {
        let bounds = MaskCache.shared.visibleBounds(asset: part.asset(for: .standing))
        let zoom = CGFloat(bounds?.zoom(toFill: Self.fill, maximum: Self.maximumZoom) ?? 1)
        let midX = CGFloat(bounds?.midX ?? 0.5)
        let midY = CGFloat(bounds?.midY ?? 0.5)
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let drawn = side * zoom
            PartView(
                part: part, pose: .standing, styles: [:], stickers: [], bodyPart: catalog.defaultPart(for: .body),
                catalog: catalog, animated: false
            )
            .frame(width: drawn, height: drawn)
            .offset(x: side / 2 - midX * drawn, y: side / 2 - midY * drawn)
        }
        .clipped()
    }
}
