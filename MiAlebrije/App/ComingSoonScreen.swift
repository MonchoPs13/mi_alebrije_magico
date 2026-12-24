import AlebrijeCore
import SwiftUI

/// Stands in for a screen a later module builds (SPEC-profiles-gallery §2.6), so every button already leads
/// somewhere: the ghost, "¡En construcción!" and a way back. Each module replaces its use here with its screen.
struct ComingSoonScreen: View {
    private enum Kind {
        case route(Route)
        case sheet(Router.Sheet)
    }

    private let kind: Kind

    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    /// A pushed screen; "🏠 Galería" leads back.
    /// - Parameter route: The screen it stands in for.
    init(route: Route) {
        kind = .route(route)
    }

    /// A sheet; "Cerrar" closes it.
    /// - Parameter sheet: The sheet it stands in for.
    init(sheet: Router.Sheet) {
        kind = .sheet(sheet)
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            switch kind {
            case .route:
                GalleryLink { router.goToGallery() }
            case .sheet:
                BigButton("comingSoon.close", meaning: .back, identifier: "comingSoon.close") { dismiss() }
            }
            Spacer()
            GhostMascot()
                .frame(width: Metrics.pickerAvatarSize * 1.5, height: Metrics.pickerAvatarSize * 1.5)
            Text("comingSoon.title")
                .alebrijeFont(.title)
                .foregroundStyle(Color.token(.crema))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("comingSoon.title")
            Spacer()
        }
        .padding(.horizontal, Metrics.screenMargin)
        .padding(.top, Metrics.screenMargin)
        .contentColumn()
        .navigationBarBackButtonHidden()
    }
}

/// The "🏠 Galería" button alone, for placeholder screens that have no profile to show next to it.
private struct GalleryLink: View {
    let action: () -> Void

    var body: some View {
        HStack {
            Button(action: action) {
                Label("nav.gallery", systemImage: "house.fill")
                    .alebrijeFont(.body)
                    .padding(.horizontal, Metrics.itemSpacing)
                    .frame(minHeight: Metrics.secondaryButtonSize)
            }
            .buttonStyle(AlebrijeButtonStyle(fill: .crema))
            .accessibilityIdentifier("topBar.gallery")
            Spacer()
        }
    }
}
