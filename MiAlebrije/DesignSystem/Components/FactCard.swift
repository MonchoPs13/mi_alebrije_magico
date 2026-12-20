import AlebrijeCore
import SwiftUI

/// A "¿Sabías que…?" card (PDF §5 Screens 1, 3, 6; §9 facts): a short fact about alebrijes or Día de Muertos,
/// at most 20 words, in the body font.
///
/// ```swift
/// FactCard(textKey: facts.next(using: &rng))   // a key such as "fact.01" from the catalog
/// ```
///
/// The fact grows with the user's text size and wraps instead of being cut off; the card grows with it.
/// VoiceOver reads the title and the fact together.
struct FactCard: View {
    private let textKey: String

    /// Creates a card.
    /// - Parameter textKey: The fact's key in `Localizable.xcstrings`, from `Catalog.factKeys`.
    init(textKey: String) {
        self.textKey = textKey
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.itemSpacing / 2) {
            Label {
                Text("fact.title")
                    .alebrijeFont(.title)
                    .foregroundStyle(Color.token(.marigold))
            } icon: {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(Color.token(.marigold))
                    .accessibilityHidden(true)
            }
            Text(LocalizedStringKey(textKey))
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.crema))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Metrics.itemSpacing * 1.5)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(.bgNightDeep))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .strokeBorder(Color.token(.marigold).opacity(0.6), lineWidth: 2)
        )
        .accessibilityElement(children: .combine)
    }
}

#Preview("Fact card") {
    FactCard(textKey: "fact.01")
        .padding(.horizontal, Metrics.screenMargin)
        .contentColumn()
}

#Preview("Fact card, largest text") {
    FactCard(textKey: "fact.01")
        .padding(.horizontal, Metrics.screenMargin)
        .contentColumn()
        .dynamicTypeSize(AppFont.largestTextSize)
}
