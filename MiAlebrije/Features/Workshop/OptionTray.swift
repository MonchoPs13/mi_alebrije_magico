import AlebrijeCore
import SwiftUI

/// The options tray the workshop screens share (SPEC-decorator §2.2): a rounded `bgNightDeep` tray with a
/// round arrow on each side, showing `visibleCount` cards at a time. It snaps to cards and can be swiped; an
/// arrow moves a page and is dimmed at the end (`CarouselPaging`, core). Screen 4 shows parts in it, Screen 5
/// paints, patterns, shines and stickers.
///
/// ```swift
/// OptionTray(items: options, selectedIndex: 1, visibleCount: 2, identifier: "builder") { option in
///     PartOptionCard(option: option, isSelected: …) { pick(option) }
/// }
/// ```
///
/// It opens on the page with the selected card, and scrolls there again when the selection changes to a card
/// off screen. Cards are keyed by position for scrolling, so give the tray an `.id(…)` that changes when its
/// items do (Screen 4 uses the category); otherwise the new items would reuse the old cards.
///
/// Identifiers: the arrows are `<identifier>.previousPage` and `<identifier>.nextPage`, the scroll view
/// `<identifier>.carousel`.
struct OptionTray<Item: Identifiable, Card: View>: View {
    private let items: [Item]
    private let selectedIndex: Int?
    private let visibleCount: Int
    private let identifier: String
    private let card: (Item) -> Card

    /// The first visible card, as reported by the scroll view.
    @State private var start: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates a tray.
    /// - Parameters:
    ///   - items: The options, in order.
    ///   - selectedIndex: The selected option's position, or `nil` when none is selected.
    ///   - visibleCount: How many cards fit at once.
    ///   - identifier: The prefix of the tray's accessibility identifiers.
    ///   - card: The card for one option, usually a button.
    init(
        items: [Item],
        selectedIndex: Int?,
        visibleCount: Int,
        identifier: String,
        @ViewBuilder card: @escaping (Item) -> Card
    ) {
        self.items = items
        self.selectedIndex = selectedIndex
        self.visibleCount = visibleCount
        self.identifier = identifier
        self.card = card
    }

    private var paging: CarouselPaging {
        CarouselPaging(visibleCount: visibleCount, optionCount: items.count)
    }

    var body: some View {
        let current = start ?? 0
        HStack(spacing: Metrics.itemSpacing / 2) {
            arrow(
                "chevron.left", labelKey: "tray.previousPage", identifier: "\(identifier).previousPage",
                enabled: paging.canGoBack(from: current)
            ) {
                move(to: paging.previous(from: current))
            }
            ScrollView(.horizontal) {
                LazyHStack(spacing: Metrics.itemSpacing) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        card(item)
                            .containerRelativeFrame(.horizontal, count: visibleCount, spacing: Metrics.itemSpacing)
                            .id(index)
                    }
                }
                .scrollTargetLayout()
            }
            // A horizontal scroll view takes all the height it's offered; keep it to the cards' height.
            .fixedSize(horizontal: false, vertical: true)
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $start, anchor: .leading)
            .accessibilityIdentifier("\(identifier).carousel")
            arrow(
                "chevron.right", labelKey: "tray.nextPage", identifier: "\(identifier).nextPage",
                enabled: paging.canGoForward(from: current)
            ) {
                move(to: paging.next(from: current))
            }
        }
        .padding(Metrics.tileInset)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(.bgNightDeep))
        )
        .onAppear { start = paging.start(showing: selectedIndex ?? 0) }
        .onChange(of: selectedIndex) {
            // A pick made elsewhere (Sorpresa) can be on another page: bring it into view.
            guard let selectedIndex, !paging.isVisible(selectedIndex, from: start ?? 0) else { return }
            move(to: paging.start(showing: selectedIndex))
        }
    }

    private func move(to index: Int) {
        if reduceMotion {
            start = index
        } else {
            withAnimation(.spring(duration: Metrics.springDuration)) { start = index }
        }
    }

    private func arrow(
        _ symbol: String, labelKey: LocalizedStringKey, identifier: String, enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .alebrijeFont(.button)
                .frame(width: Metrics.minimumTouchTarget, height: Metrics.minimumTouchTarget)
        }
        .buttonStyle(AlebrijeButtonStyle(fill: .moradoJugar, shape: .circle))
        .disabled(!enabled)
        .accessibilityLabel(Text(labelKey))
        .accessibilityIdentifier(identifier)
    }
}
