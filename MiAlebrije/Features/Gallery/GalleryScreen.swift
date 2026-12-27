import AlebrijeCore
import SwiftData
import SwiftUI

/// Screen 3, Mi Galería (PDF §5 Screen 3): the child's hub, and the root of the navigation stack.
///
/// The header ("¡Hola, {nombre}!" and "Salir"), the title with "¿Sabías que?", the guest banner for guests, the
/// grid of saved alebrijes (or the empty state), and at the bottom either the two pinned buttons or, while a tile
/// is selected, the action bar.
struct GalleryScreen: View {
    @Query private var profiles: [Profile]
    @Query private var alebrijes: [Alebrije]
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(ToastCenter.self) private var toasts: ToastCenter?
    @State private var facts = FactProvider(CatalogLoader.app.factKeys)
    @State private var screenWidth: CGFloat = 0
    @State private var selection = GallerySelection()
    @State private var pulseID: UUID?
    @State private var pendingDelete: Alebrije?
    @Environment(Library.self) private var library
    @Environment(ThumbnailCache.self) private var thumbnails
    @Environment(\.catalog) private var catalog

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
                .layoutPriority(1)
            title
                .layoutPriority(1)
            if session.isGuest {
                GuestBanner()
            }
            GalleryGrid(alebrijes: alebrijes, screenWidth: screenWidth, selection: $selection, pulseID: pulseID)
                .frame(maxHeight: .infinity)
            bottomButtons
                .homeIndicatorClearance()
                .layoutPriority(1)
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
        .onAppear {
            // The tile of the alebrije just saved pulses once, then the session forgets it.
            pulseID = session.lastSavedAlebrijeID
            session.lastSavedAlebrijeID = nil
            // Back in the gallery means out of the workshop: a leftover draft is dropped (SPEC-builder §2.1).
            session.discardDraft()
        }
        .onChange(of: alebrijes.map(\.id)) { _, ids in
            selection.keep(onlyAmong: ids)
        }
        .alert(
            deleteTitle, isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            presenting: pendingDelete
        ) { alebrije in
            Button("gallery.delete.confirm", role: .destructive) { delete(alebrije) }
            Button("gallery.delete.cancel", role: .cancel) {}
        }
    }

    /// "+ Crear Alebrije" and "Mis Fotos", or the action bar while a tile is selected.
    @ViewBuilder private var bottomButtons: some View {
        if let id = selection.selectedID, let selected = alebrijes.first(where: { $0.id == id }) {
            ActionBar(
                onPlay: { _ = router.play(.alebrije(id)) },
                onEdit: {
                    session.startEditing(id, config: selected.config, catalog: catalog)
                    // Coming back from the workshop shows the gallery's own buttons, not a stale action bar.
                    selection.clear()
                    router.openWorkshop()
                },
                onDelete: { pendingDelete = selected },
                onClose: { selection.clear() })
        } else {
            VStack(spacing: Metrics.itemSpacing) {
                BigButton("gallery.create", icon: "plus", meaning: .advance, identifier: "gallery.create") {
                    session.startNewDraft(catalog: catalog)
                    router.openWorkshop()
                }
                BigButton("nav.photos", icon: "photo.on.rectangle", meaning: .photos, identifier: "gallery.photos") {
                    router.openPhotos()
                }
            }
        }
    }

    /// "¿Borrar a {nombre}? No se puede deshacer".
    private var deleteTitle: Text {
        Text(String(format: String(localized: "gallery.delete.title"), pendingDelete?.name ?? ""))
    }

    /// "Sí, borrar": deletes the alebrije and its thumbnail; its photos stay. A failure shows a toast.
    private func delete(_ alebrije: Alebrije) {
        let path = alebrije.thumbnailPath
        selection.clear()
        Task {
            // Spelled out: inside a closure the error would otherwise be `any Error`.
            do throws(StorageError) {
                try await library.delete(alebrije)
                thumbnails.remove(path)
            } catch {
                toasts?.show(error.messageKey)
            }
        }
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
            Button {
                session.signOut()
                router.reset()
            } label: {
                Text("gallery.exit")
                    .alebrijeFont(.button)
                    .lineLimit(1)
                    .padding(.horizontal, Metrics.itemSpacing)
                    .frame(minHeight: Metrics.minimumTouchTarget)
            }
            .buttonStyle(AlebrijeButtonStyle(meaning: .back))
            .fixedSize()
            .accessibilityIdentifier("gallery.exit")
        }
    }
}
