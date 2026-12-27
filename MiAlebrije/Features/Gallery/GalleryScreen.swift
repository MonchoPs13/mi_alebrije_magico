import AlebrijeCore
import SwiftData
import SwiftUI

/// Screen 3, Mi Galería (PDF §5 Screen 3): the child's hub, and the root of the navigation stack.
///
/// The header ("¡Hola, {nombre}!" and "Salir"), the title with "¿Sabías que?", the guest banner for guests, the
/// grid of saved alebrijes (or the empty state), and the two pinned buttons. PG8 adds the selection and its
/// action bar.
struct GalleryScreen: View {
    @Query private var profiles: [Profile]
    @Query private var alebrijes: [Alebrije]
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(ToastCenter.self) private var toasts: ToastCenter?
    @State private var facts = FactProvider(CatalogLoader.app.factKeys)
    @State private var screenWidth: CGFloat = 0

    /// Creates the gallery.
    /// - Parameter profileID: The active profile, or `nil` for a guest.
    init(profileID: UUID?) {
        let id = profileID ?? UUID()  // a guest matches no profile and owns no alebrijes
        _profiles = Query(filter: #Predicate<Profile> { $0.id == id })
        _alebrijes = Query(Queries.alebrijes(of: id))
    }

    var body: some View {
        let profile = profiles.first
        VStack(spacing: Metrics.itemSpacing * 2) {
            header(profile)
            title
            if session.isGuest {
                GuestBanner()
            }
            GalleryGrid(alebrijes: alebrijes, screenWidth: screenWidth)
                .frame(maxHeight: .infinity)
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
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            screenWidth = $0
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    /// "Mi Galería" with papel picado, and the small "¿Sabías que?" button that shows a fact, never the same one
    /// twice in a row.
    private var title: some View {
        VStack(spacing: Metrics.itemSpacing / 2) {
            TitleBanner("gallery.title", decorations: .calaveritas, identifier: "gallery.title")
            Button {
                var random = SystemRandomNumberGenerator()
                if let key = facts?.next(using: &random) {
                    toasts?.show(key)
                }
            } label: {
                Label("gallery.factButton", systemImage: "questionmark.bubble.fill")
            }
            .alebrijeFont(.caption)
            .foregroundStyle(Color.token(.marigold))
            .frame(minHeight: Metrics.minimumTouchTarget)
            .accessibilityIdentifier("gallery.fact")
        }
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
