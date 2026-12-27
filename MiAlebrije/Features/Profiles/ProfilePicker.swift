import AlebrijeCore
import SwiftUI

/// "¿Quién juega?" (PDF §5 Screen 2 State B): a bubble per profile, most recently used first, then
/// "+ Nuevo perfil" while there's room, the guest link, and a small "Papás" button at the top right.
///
/// A bubble signs that child in, which opens their gallery. Two columns on iPhone, three on iPad.
struct ProfilePicker: View {
    private let profiles: [Profile]
    private let onNewProfile: () -> Void
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(Library.self) private var library
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Creates the picker.
    /// - Parameters:
    ///   - profiles: The profiles, most recently used first.
    ///   - onNewProfile: "+ Nuevo perfil": opens ``CreateProfileForm``.
    init(profiles: [Profile], onNewProfile: @escaping () -> Void) {
        self.profiles = profiles
        self.onNewProfile = onNewProfile
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.itemSpacing * 2) {
                HStack {
                    Spacer()
                    parentsButton
                }
                TitleBanner("profile.pick.title", identifier: "profile.title")
                bubbles
                Button("profile.playAsGuest") { session.enterGuest() }
                    .alebrijeFont(.body)
                    .foregroundStyle(Color.token(.crema))
                    .underline()
                    .frame(minHeight: Metrics.minimumTouchTarget)
                    .accessibilityIdentifier("profile.guest")
            }
            .padding(Metrics.screenMargin)
        }
        .contentColumn()
    }

    private var bubbles: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: Metrics.itemSpacing),
            count: sizeClass == .regular ? 3 : 2)
        return LazyVGrid(columns: columns, spacing: Metrics.itemSpacing * 2) {
            ForEach(Array(profiles.enumerated()), id: \.element.id) { index, profile in
                Button {
                    session.signIn(profile, library: library)
                } label: {
                    AvatarBubble(avatarID: profile.avatarID, name: profile.name, size: Metrics.pickerAvatarSize)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: profile.name))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("profile.bubble.\(index)")
            }
            if ProfileRules.canCreate(count: profiles.count) {
                newProfileBubble
            }
        }
    }

    /// "+ Nuevo perfil": a dashed circle with a plus, the same size as the profile bubbles.
    private var newProfileBubble: some View {
        Button(action: onNewProfile) {
            VStack(spacing: Metrics.itemSpacing / 2) {
                Image(systemName: "plus")
                    .alebrijeFont(.title)
                    .foregroundStyle(Color.token(.marigold))
                    .frame(width: Metrics.pickerAvatarSize, height: Metrics.pickerAvatarSize)
                    .overlay {
                        Circle().strokeBorder(
                            Color.token(.marigold),
                            style: StrokeStyle(lineWidth: Metrics.selectionRingWidth, dash: [Metrics.itemSpacing]))
                    }
                Text("profile.new")
                    .alebrijeFont(.caption)
                    .foregroundStyle(Color.token(.crema))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("profile.new"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("profile.new")
    }

    /// "Papás": small on purpose, so children leave it alone; the parental gate behind it is the real lock.
    private var parentsButton: some View {
        Button {
            router.present(.parental)
        } label: {
            Label("profile.parents", systemImage: "gearshape.fill")
        }
        .alebrijeFont(.caption)
        .foregroundStyle(Color.token(.crema))
        .frame(minHeight: Metrics.minimumTouchTarget)
        .accessibilityIdentifier("profile.parents")
    }
}
