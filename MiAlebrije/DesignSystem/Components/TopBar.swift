import AlebrijeCore
import SwiftUI

/// The bar at the top of Screens 4–8 (PDF §3 "Consistent navigation"): a "Galería" button with a house on the
/// left, and the child's name and avatar on the right.
///
/// ```swift
/// TopBar(profileName: profile?.name, avatarID: profile?.avatarID) { router.goToGallery() }
/// ```
///
/// There is never a back arrow here: "Galería" goes straight home, which is deliberately different from
/// stepping back with "Anterior". It's cream rather than red so it doesn't read as "back" either. Asking
/// "¿Salir sin guardar?" before leaving the workshop is the screen's job.
struct TopBar: View {
    private let profileName: String?
    private let avatarID: String?
    private let onGallery: () -> Void

    /// Creates the bar.
    /// - Parameters:
    ///   - profileName: The child's name, or `nil` for a guest ("Invitado").
    ///   - avatarID: The child's avatar ID, or `nil` for a guest (the ghost).
    ///   - onGallery: Goes to Mi Galería.
    init(profileName: String?, avatarID: String?, onGallery: @escaping () -> Void) {
        self.profileName = profileName
        self.avatarID = avatarID
        self.onGallery = onGallery
    }

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            Button(action: onGallery) {
                HStack(spacing: Metrics.itemSpacing / 2) {
                    Image(systemName: "house.fill")
                        .accessibilityHidden(true)
                    Text("nav.gallery")
                        .lineLimit(1)
                }
                .alebrijeFont(.body)
                .padding(.horizontal, Metrics.itemSpacing)
                .frame(minHeight: Metrics.secondaryButtonSize)
            }
            .buttonStyle(AlebrijeButtonStyle(fill: .crema))
            .fixedSize()
            .accessibilityIdentifier("topBar.gallery")

            Spacer(minLength: Metrics.itemSpacing)

            HStack(spacing: Metrics.itemSpacing) {
                nameText
                    .alebrijeFont(.body)
                    .foregroundStyle(Color.token(.crema))
                    .lineLimit(1)
                    .truncationMode(.tail)
                AvatarBubble(avatarID: avatarID, size: Metrics.headerAvatarSize)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("topBar.profile")
        }
        .padding(.top, Metrics.itemSpacing / 2)
    }

    private var nameText: Text {
        if let profileName {
            Text(verbatim: profileName)
        } else {
            Text("profile.guestName")
        }
    }
}

#Preview("Top bar") {
    VStack(spacing: Metrics.itemSpacing * 2) {
        TopBar(profileName: "Xóchitl", avatarID: "avatar_xolo") {}
        TopBar(profileName: nil, avatarID: nil) {}
        Spacer()
    }
    .padding(.horizontal, Metrics.screenMargin)
    .contentColumn()
}
