import AlebrijeCore
import SwiftData
import SwiftUI

/// Screen 2, Perfil Mágico (PDF §5 Screen 2): "¡Crea tu perfil!" when there are no profiles, otherwise
/// "¿Quién juega?" with a bubble per profile, most recently used first.
///
/// For now State A has only its title and the guest link (PG5 adds the avatars, the name field and
/// "¡A crear!"), and State B has the bubbles and the guest link (PG6 adds "+ Nuevo perfil" and "Papás").
struct ProfileScreen: View {
    @Query(Queries.profiles) private var profiles: [Profile]
    @Environment(AppSession.self) private var session
    @Environment(Library.self) private var library
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.itemSpacing * 2) {
                if profiles.isEmpty {
                    TitleBanner("profile.create.title", decorations: .calaveritas, identifier: "profile.title")
                } else {
                    TitleBanner("profile.pick.title", identifier: "profile.title")
                    bubbles
                }
                Button("profile.playAsGuest") { session.enterGuest() }
                    .alebrijeFont(.body)
                    .foregroundStyle(Color.token(.crema))
                    .underline()
                    .frame(minHeight: Metrics.minimumTouchTarget)
                    .accessibilityIdentifier("profile.guest")
            }
            .padding(.horizontal, Metrics.screenMargin)
            .padding(.vertical, Metrics.screenMargin)
        }
        .contentColumn()
    }

    /// Two columns on iPhone, three on iPad (PDF §5 Screen 2).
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
        }
    }
}
