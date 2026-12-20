import AlebrijeCore
import SwiftUI

/// Every design-system component on one screen (SPEC-design-system §2.7). It's the app's root until
/// `profiles-gallery` builds Screen 1, and it's what the UI tests screenshot for review.
///
/// Sections: buttons, layout and motion, messages, bars and identity, then colors (with each label's contrast)
/// and fonts. "¡Guardar!" and the camera show their real toasts. Section headings and captions are developer
/// notes, so they aren't localized. When you add a component, add it here and a step to `LaunchTests`. Section headings and demo captions are developer notes, so they aren't
/// localized.
struct DesignShowcaseScreen: View {
    @State private var selectedCategory = PartSlot.head
    @State private var shakes = 0
    @State private var name = ""
    @State private var nameShakes = 0
    @Environment(ToastCenter.self) private var toasts: ToastCenter?

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.itemSpacing * 2) {
                TitleBanner("app.name", identifier: "showcase.title")
                buttons
                layoutAndMotion
                messages
                barsAndIdentity
                colors
                fonts
            }
            .padding(.horizontal, Metrics.screenMargin)
            .padding(.bottom, Metrics.itemSpacing * 2)
        }
        .contentColumn()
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
                BigButton("action.save", icon: "heart.fill", meaning: .save, identifier: "showcase.save") {
                    toasts?.show("toast.saved")
                }
            }
            BigButtonPair {
                BigButton("nav.photos", icon: "photo.on.rectangle", meaning: .photos, identifier: "showcase.photos") {}
            } trailing: {
                BigButton("nav.next", meaning: .advance, identifier: "showcase.disabled") {}
                    .disabled(true)
            }
            ShowcaseCaption("Every ButtonMeaning; the last one is disabled (keep those rare)")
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
                ) {
                    toasts?.show("toast.photoSaved", action: ToastAction(titleKey: "toast.viewPhotos") {})
                }
            }
        }
    }
}

extension DesignShowcaseScreen {
    fileprivate var layoutAndMotion: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            ShowcaseHeading("Layout and motion")
            TitleBanner("fact.title", decorations: .calaveritas)
            NightBackground(glowAt: .center)
                .frame(height: 160)
                .overlay {
                    Image(systemName: "sparkles")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Color.token(.marigold))
                        .breathing()
                }
                .clipShape(RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    ShowcaseCaption("NightBackground(glowAt: .center) · .breathing()")
                }
            Button {
                shakes += 1
            } label: {
                Text(verbatim: "Tap to shake")
                    .alebrijeFont(.body)
                    .foregroundStyle(Color.token(.bgNight))
                    .frame(maxWidth: .infinity, minHeight: Metrics.textFieldHeight)
                    .background(Capsule().fill(Color.token(.crema)))
            }
            .buttonStyle(.plain)
            .shake(trigger: shakes)
            .accessibilityIdentifier("showcase.shake")
            ShowcaseCaption(".shake(trigger:) — a fade under Reduce Motion · .contentColumn() caps this page at 600 pt")
        }
    }
}

extension DesignShowcaseScreen {
    fileprivate var messages: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            ShowcaseHeading("Messages")
            GhostTip("decorator.hint.paint", identifier: "showcase.ghostTip")
            FactCard(textKey: "fact.01")
                .accessibilityIdentifier("showcase.fact")
            ShowcaseCaption("Toasts: tap «¡Guardar!» or the camera above")
        }
    }
}

extension DesignShowcaseScreen {
    fileprivate var barsAndIdentity: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            ShowcaseHeading("Bars and identity")
            TopBar(profileName: "Xóchitl", avatarID: "avatar_xolo") {}
            TopBar(profileName: nil, avatarID: nil) {}
            ShowcaseCaption("TopBar: a child (art missing → ghost) and a guest")
            HStack(alignment: .top, spacing: Metrics.itemSpacing * 2) {
                AvatarBubble(avatarID: "avatar_calaverita", name: "Citlali", size: Metrics.pickerAvatarSize)
                AvatarBubble(avatarID: "avatar_cempasuchil", name: "Tizoc")
                AvatarBubble(avatarID: nil, name: "Invitado")
            }
            CreamTextField("profile.namePrompt", text: $name, identifier: "showcase.name") {
                if name.trimmingCharacters(in: .whitespaces).isEmpty {
                    nameShakes += 1
                }
            }
            .shake(trigger: nameShakes)
            ShowcaseCaption("Tap «Listo» with an empty name to shake")
            WorkshopBottomBar(onBack: nil, forward: .next) {}
            WorkshopBottomBar(onBack: {}, forward: .next) {}
            WorkshopBottomBar(onBack: {}, forward: .finish) {}
            ShowcaseCaption("WorkshopBottomBar on Screens 4, 5 and 6")
        }
    }
}

extension DesignShowcaseScreen {
    fileprivate var colors: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            ShowcaseHeading("Colors")
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 140), spacing: Metrics.itemSpacing)],
                spacing: Metrics.itemSpacing
            ) {
                ForEach(ColorToken.allCases, id: \.self) { token in
                    ColorSwatch(token: token)
                }
            }
            ShowcaseCaption("Each color with its label color and their contrast; PDF §11 asks for 4.5:1")
        }
    }

    fileprivate var fonts: some View {
        VStack(alignment: .leading, spacing: Metrics.itemSpacing) {
            ShowcaseHeading("Fonts")
            ForEach(AppFont.allCases, id: \.self) { style in
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "¡Hola, Xóchitl! ¿Qué ñandú?")
                        .alebrijeFont(style)
                        .foregroundStyle(Color.token(.crema))
                    ShowcaseCaption("\(style) · \(Int(style.size)) pt · \(style.faceDescription)")
                }
            }
            ShowcaseCaption(
                AppFont.isInstalled("Baloo2-Bold") ? "Baloo 2 is loaded" : "Baloo 2 is MISSING: fallback in use"
            )
            .accessibilityIdentifier("showcase.fontStatus")
        }
    }
}

/// One color token, its name and hex value, drawn in its label color with their contrast ratio.
private struct ColorSwatch: View {
    let token: ColorToken

    var body: some View {
        let ratio = Contrast.ratio(token.rgba, token.label.rgba)
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: token.rawValue)
                .alebrijeFont(.caption)
            Text(verbatim: "\(token.hex) · \(ratio.formatted(.number.precision(.fractionLength(1)))):1")
                .alebrijeFont(.caption)
        }
        .foregroundStyle(Color.token(token.label))
        .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight, alignment: .leading)
        .padding(Metrics.itemSpacing)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(token))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .strokeBorder(Color.token(.crema).opacity(0.3), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

extension AppFont {
    /// What the showcase prints about the face in use.
    fileprivate var faceDescription: String {
        switch face() {
        case .baloo(let name): name
        case .systemRounded: "SF Pro Rounded"
        }
    }
}

/// A one-line developer note under a demo.
private struct ShowcaseCaption: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(verbatim: text)
            .alebrijeFont(.caption)
            .foregroundStyle(Color.token(.crema).opacity(0.85))
            .padding(Metrics.itemSpacing / 2)
            .frame(maxWidth: .infinity, alignment: .leading)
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
