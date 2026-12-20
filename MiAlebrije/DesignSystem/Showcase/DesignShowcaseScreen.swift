import AlebrijeCore
import SwiftUI

/// Every design-system component on one screen (SPEC-design-system §2.7). It's the app's root until
/// `profiles-gallery` builds Screen 1, and it's what the UI tests screenshot for review.
///
/// Sections are added as components are built: buttons now; layout, messages and bars in DS7–DS9; colors and
/// fonts in DS10. Section headings are developer notes, so they aren't localized.
struct DesignShowcaseScreen: View {
    @State private var selectedCategory = PartSlot.head

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.itemSpacing * 2) {
                Text("app.name")
                    .alebrijeFont(.display)
                    .foregroundStyle(Color.token(.marigold))
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("showcase.title")
                buttons
            }
            .padding(.horizontal, Metrics.screenMargin)
            .padding(.vertical, Metrics.itemSpacing * 2)
        }
        .background(Color.token(.bgNight).ignoresSafeArea())
    }

    private var buttons: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            ShowcaseHeading("Buttons")
            BigButton(
                "nav.next", icon: "arrow.right", iconSide: .trailing, meaning: .advance, identifier: "showcase.next"
            ) {}
            BigButtonPair {
                BigButton("action.play", icon: "party.popper.fill", meaning: .play, identifier: "showcase.play") {}
            } trailing: {
                BigButton("action.save", icon: "heart.fill", meaning: .save, identifier: "showcase.save") {}
            }
            BigButtonPair {
                BigButton("nav.previous", icon: "arrow.left", meaning: .back, identifier: "showcase.previous") {}
            } trailing: {
                BigButton(
                    "nav.finish", icon: "checkmark", iconSide: .trailing, meaning: .advance,
                    identifier: "showcase.finish"
                ) {}
            }
            HStack(spacing: Metrics.itemSpacing) {
                ForEach(PartSlot.allCases, id: \.self) { slot in
                    CategoryButton(
                        slot.showcaseTitleKey,
                        icon: slot.showcaseIcon,
                        color: slot.showcaseColor,
                        isSelected: selectedCategory == slot,
                        identifier: "showcase.category.\(slot.rawValue)"
                    ) {
                        selectedCategory = slot
                    }
                }
            }
            HStack(alignment: .top, spacing: Metrics.itemSpacing * 2) {
                RoundLabeledButton(
                    "action.undo", icon: "arrow.uturn.backward", color: .moradoJugar, identifier: "showcase.undo"
                ) {}
                RoundLabeledButton(
                    "action.clearAll", icon: "trash.fill", color: .rojoRegresar, identifier: "showcase.clearAll"
                ) {}
                RoundLabeledButton(
                    "action.photo", icon: "camera.fill", color: .azulFotos, size: .large, identifier: "showcase.camera"
                ) {}
            }
        }
    }
}

/// A section heading on the showcase.
private struct ShowcaseHeading: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(verbatim: text)
            .alebrijeFont(.title)
            .foregroundStyle(Color.token(.crema))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

extension PartSlot {
    /// The category label (PDF §5 Screen 4). The builder module will own these.
    fileprivate var showcaseTitleKey: LocalizedStringKey {
        switch self {
        case .head: "category.head"
        case .body: "category.body"
        case .wings: "category.wings"
        case .tail: "category.tail"
        }
    }

    /// The category color (PDF §5 Screen 4: Cabeza marigold, Cuerpo pink, Alas purple, Cola turquoise).
    fileprivate var showcaseColor: ColorToken {
        switch self {
        case .head: .marigold
        case .body: .rosaMexicano
        case .wings: .moradoJugar
        case .tail: .turquesa
        }
    }

    /// A stand-in SF Symbol until the custom icons exist.
    fileprivate var showcaseIcon: String {
        switch self {
        case .head: "face.smiling"
        case .body: "pawprint.fill"
        case .wings: "bird.fill"
        case .tail: "tornado"
        }
    }
}

#Preview {
    DesignShowcaseScreen()
        .environment(\.soundPlayer, RecordingSoundPlayer())
        .environment(\.hapticPlayer, RecordingHapticPlayer())
}
