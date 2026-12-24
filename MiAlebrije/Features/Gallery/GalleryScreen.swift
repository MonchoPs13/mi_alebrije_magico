import AlebrijeCore
import SwiftData
import SwiftUI

/// Screen 3, Mi Galería (PDF §5 Screen 3): the child's hub, and the root of the navigation stack.
///
/// For now it has the header ("¡Hola, {nombre}!" and "Salir"), the title and the two pinned buttons. PG7 adds
/// the grid, the empty state and the guest banner; PG8 the selection and its action bar.
struct GalleryScreen: View {
    @Query private var profiles: [Profile]
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router

    /// Creates the gallery.
    /// - Parameter profileID: The active profile, or `nil` for a guest.
    init(profileID: UUID?) {
        let id = profileID ?? UUID()  // a guest matches no profile
        _profiles = Query(filter: #Predicate<Profile> { $0.id == id })
    }

    var body: some View {
        let profile = profiles.first
        VStack(spacing: Metrics.itemSpacing * 2) {
            header(profile)
            TitleBanner("gallery.title", decorations: .calaveritas, identifier: "gallery.title")
            Spacer()
            VStack(spacing: Metrics.itemSpacing) {
                BigButton("gallery.create", icon: "plus", meaning: .advance, identifier: "gallery.create") {
                    router.openWorkshop()
                }
                BigButton("nav.photos", icon: "photo.on.rectangle", meaning: .photos, identifier: "gallery.photos") {
                    router.openPhotos()
                }
            }
            .homeIndicatorClearance()
        }
        .padding(.horizontal, Metrics.screenMargin)
        .padding(.top, Metrics.itemSpacing)
        .contentColumn()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func header(_ profile: Profile?) -> some View {
        HStack(spacing: Metrics.itemSpacing) {
            AvatarBubble(avatarID: profile?.avatarID, size: Metrics.headerAvatarSize)
            Group {
                if let profile {
                    Text(String(format: String(localized: "gallery.hello"), profile.name))
                } else {
                    Text("gallery.helloGuest")
                }
            }
            .alebrijeFont(.title)
            .foregroundStyle(Color.token(.crema))
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .accessibilityIdentifier("gallery.hello")
            Spacer(minLength: 0)
            Button("gallery.exit") {
                session.signOut()
                router.reset()
            }
            .alebrijeFont(.button)
            .padding(.horizontal, Metrics.itemSpacing)
            .frame(minHeight: Metrics.minimumTouchTarget)
            .buttonStyle(AlebrijeButtonStyle(meaning: .back))
            .accessibilityIdentifier("gallery.exit")
        }
    }
}
