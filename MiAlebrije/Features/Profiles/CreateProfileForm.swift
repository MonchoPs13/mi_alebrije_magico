import AlebrijeCore
import SwiftUI

/// "¡Crea tu perfil!" (PDF §5 Screen 2 State A): three avatars, the name field, "¡A crear!", and the guest link.
///
/// It shows on Screen 2 when there are no profiles or a child taps "+ Nuevo perfil", and as a sheet from the
/// guest banner's "Crear perfil". Either way, a new profile gets confetti and is signed in, which opens its empty
/// gallery; in the sheet, signing in also closes it.
struct CreateProfileForm: View {
    /// Where the form is shown, which decides its way out.
    enum Context {
        /// Screen 2 with no profiles: only the guest link.
        case firstProfile
        /// Screen 2 from "+ Nuevo perfil": "← Atrás" back to "¿Quién juega?", and the guest link.
        case anotherProfile(back: () -> Void)
        /// A sheet from the guest banner: "Cerrar" instead of the guest link.
        case sheet
    }

    private let context: Context
    private let onCreate: () -> Void
    @State private var model: CreateProfileModel
    @State private var celebrating = false
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(Library.self) private var library
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.soundPlayer) private var sound

    /// Creates the form.
    /// - Parameters:
    ///   - context: Where it's shown.
    ///   - avatarIDs: The avatars to choose from.
    ///   - onCreate: Called as soon as the profile is saved, before the confetti and the sign-in.
    init(
        context: Context, avatarIDs: [String] = CatalogLoader.app.avatars.map(\.id), onCreate: @escaping () -> Void = {}
    ) {
        self.context = context
        self.onCreate = onCreate
        _model = State(initialValue: CreateProfileModel(avatarIDs: avatarIDs))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.itemSpacing * 2) {
                if case .anotherProfile(let back) = context {
                    backButton(back)
                }
                TitleBanner("profile.create.title", decorations: .calaveritas, identifier: "profile.title")
                avatars
                CreamTextField("profile.namePrompt", text: $model.name, identifier: "profile.name") { create() }
                    .shake(trigger: model.emptyAttempts)
                if let messageKey = model.messageKey {
                    GhostTip(messageKey, identifier: "profile.message")
                }
                BigButton("profile.create.button", icon: "sparkles", meaning: .advance, identifier: "profile.create") {
                    create()
                }
                .disabled(celebrating)
                if case .sheet = context {
                    Button("comingSoon.close") { router.dismissSheet() }
                        .alebrijeFont(.body)
                        .foregroundStyle(Color.token(.crema))
                        .underline()
                        .frame(minHeight: Metrics.minimumTouchTarget)
                        .accessibilityIdentifier("profile.close")
                } else {
                    Button("profile.playAsGuest") { session.enterGuest() }
                        .alebrijeFont(.body)
                        .foregroundStyle(Color.token(.crema))
                        .underline()
                        .frame(minHeight: Metrics.minimumTouchTarget)
                        .accessibilityIdentifier("profile.guest")
                }
            }
            .padding(Metrics.screenMargin)
        }
        .scrollDismissesKeyboard(.interactively)
        .contentColumn()
        .overlay {
            if celebrating { ConfettiBurst() }
        }
    }

    /// The three avatars; smaller when they don't fit across at full size.
    private var avatars: some View {
        ViewThatFits(in: .horizontal) {
            avatarRow(size: Metrics.pickerAvatarSize)
            avatarRow(size: Metrics.pickerAvatarSize * Metrics.compactAvatarScale)
        }
        .padding(.vertical, Metrics.itemSpacing)
    }

    private func avatarRow(size: CGFloat) -> some View {
        HStack(spacing: Metrics.itemSpacing) {
            ForEach(Array(model.avatarIDs.enumerated()), id: \.element) { index, avatarID in
                let isSelected = model.selectedAvatarID == avatarID
                Button {
                    model.selectedAvatarID = avatarID
                } label: {
                    AvatarBubble(avatarID: avatarID, size: size)
                        .padding(Metrics.selectionRingWidth)
                        .overlay {
                            if isSelected {
                                Circle().strokeBorder(Color.token(.marigold), lineWidth: Metrics.selectionRingWidth)
                            }
                        }
                        .scaleEffect(isSelected ? Metrics.selectedAvatarScale : 1)
                        .alebrijeSpring(value: isSelected)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(LocalizedStringKey("avatar.name.\(avatarID)")))
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("profile.avatar.\(index)")
            }
        }
    }

    private func backButton(_ back: @escaping () -> Void) -> some View {
        HStack {
            Button(action: back) {
                Label("nav.back", systemImage: "arrow.left")
                    .alebrijeFont(.button)
                    .lineLimit(1)
                    .padding(.horizontal, Metrics.itemSpacing)
                    .frame(minHeight: Metrics.minimumTouchTarget)
            }
            .buttonStyle(AlebrijeButtonStyle(meaning: .back))
            .fixedSize()
            .accessibilityIdentifier("profile.back")
            Spacer()
        }
    }

    /// "¡A crear!": saves the profile, celebrates, then signs in (which opens the gallery and closes the sheet).
    private func create() {
        guard !celebrating, let profile = model.create(in: library) else { return }
        onCreate()
        sound?.play(.fanfare)
        celebrating = true
        Task {
            if !reduceMotion { try? await Task.sleep(for: ConfettiBurst.duration) }
            session.signIn(profile, library: library)
            if case .sheet = context { router.dismissSheet() }
        }
    }
}
