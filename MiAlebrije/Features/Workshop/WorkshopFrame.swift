import AlebrijeCore
import SwiftData
import SwiftUI

/// What Screens 4, 5 and 6 share (PDF §3 "Consistent navigation", SPEC-builder §2.2): the top bar with
/// "🏠 Galería" and the child's name, the screen's content, and the workshop bottom bar.
///
/// ```swift
/// WorkshopFrame(onBack: nil, forward: .next, onForward: { router.next() }, content: { draft in
///     AlebrijeView(config: draft.config, pose: .standing)
/// })
/// ```
///
/// "🏠 Galería" leaves at once when nothing is unsaved; otherwise it asks "¿Salir sin guardar? Tu alebrije se
/// perderá" ("Sí, salir" / "Seguir creando"). The system back button is hidden, which also turns off the edge
/// swipe, so a child can't leave without that question.
struct WorkshopFrame<Content: View>: View {
    private let onBack: (() -> Void)?
    private let forward: WorkshopBottomBar.Forward
    private let onForward: () -> Void
    private let content: (AlebrijeDraft) -> Content

    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @State private var confirmingExit = false
    /// The draft this screen opened with. Leaving drops the session's draft while the screen is still sliding
    /// away; this keeps it on screen until then.
    @State private var heldDraft: AlebrijeDraft?

    /// Creates the frame.
    /// - Parameters:
    ///   - onBack: "← Anterior", or `nil` on Screen 4.
    ///   - forward: "Siguiente →" or "Terminar ✔".
    ///   - onForward: What the forward button does.
    ///   - content: The screen's content, given the draft.
    init(
        onBack: (() -> Void)?,
        forward: WorkshopBottomBar.Forward,
        onForward: @escaping () -> Void,
        @ViewBuilder content: @escaping (AlebrijeDraft) -> Content
    ) {
        self.onBack = onBack
        self.forward = forward
        self.onForward = onForward
        self.content = content
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing) {
            WorkshopTopBar(profileID: session.profileID, onGallery: { leave() })
                .layoutPriority(1)
            if let draft = session.draft ?? heldDraft {
                content(draft)
                    .frame(maxHeight: .infinity)
                WorkshopBottomBar(onBack: onBack, forward: forward, onForward: onForward)
                    .layoutPriority(1)
            } else {
                MissingDraft()
            }
        }
        .padding(.horizontal, Metrics.screenMargin)
        .padding(.top, Metrics.itemSpacing)
        .contentColumn(glowAt: .center)
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            heldDraft = session.draft ?? heldDraft
        }
        .alert("workshop.exit.title", isPresented: $confirmingExit) {
            Button("workshop.exit.confirm", role: .destructive, action: goToGallery)
            Button("workshop.exit.cancel", role: .cancel) {}
        }
    }

    /// "🏠 Galería": leave now, or ask first when something is unsaved.
    private func leave() {
        switch router.galleryRequest(hasUnsavedChanges: session.draft?.hasUnsavedChanges ?? false) {
        case .go: goToGallery()
        case .confirmDiscard: confirmingExit = true
        }
    }

    private func goToGallery() {
        session.discardDraft()
        router.goToGallery()
    }
}

/// The top bar with the active profile's name and avatar, or "Invitado" and the ghost for a guest.
private struct WorkshopTopBar: View {
    @Query private var profiles: [Profile]
    private let onGallery: () -> Void

    init(profileID: UUID?, onGallery: @escaping () -> Void) {
        let id = profileID ?? UUID()  // a guest matches no profile
        _profiles = Query(filter: #Predicate<Profile> { $0.id == id })
        self.onGallery = onGallery
    }

    var body: some View {
        let profile = profiles.first
        TopBar(profileName: profile?.name, avatarID: profile?.avatarID, onGallery: onGallery)
    }
}

/// Shown if a workshop screen opens with no draft, which the gallery's buttons never allow. "🏠 Galería" in the
/// top bar leads back.
private struct MissingDraft: View {
    var body: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            Spacer(minLength: 0)
            GhostMascot()
                .frame(width: Metrics.pickerAvatarSize, height: Metrics.pickerAvatarSize)
            Text("workshop.noDraft")
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.crema))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("workshop.noDraft")
            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity)
    }
}
