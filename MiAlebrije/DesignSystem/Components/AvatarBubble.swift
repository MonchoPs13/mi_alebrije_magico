import AlebrijeCore
import SwiftUI
import UIKit

/// A child's avatar in a circle (PDF §5 Screens 2, 3 and the top bar): the catalog image named after the avatar
/// ID (`avatar_xolo`), or the ghost mascot for guests and while the art is missing. An optional name goes
/// underneath.
///
/// ```swift
/// AvatarBubble(avatarID: profile.avatarID, name: profile.name, size: Metrics.pickerAvatarSize)
/// ```
///
/// The name is the child's own text, so it's shown verbatim, never looked up as a localization key.
struct AvatarBubble: View {
    private let avatarID: String?
    private let name: String?
    private let size: CGFloat

    /// Width of the marigold ring around the circle.
    private static var ringWidth: CGFloat { 3 }

    /// Creates a bubble.
    /// - Parameters:
    ///   - avatarID: The catalog avatar ID, which is also the image name; `nil` for a guest (the ghost).
    ///   - name: The child's name, shown under the circle; `nil` for none.
    ///   - size: The circle's diameter: `Metrics.headerAvatarSize` (56) or `Metrics.pickerAvatarSize` (104).
    init(avatarID: String?, name: String? = nil, size: CGFloat = Metrics.headerAvatarSize) {
        self.avatarID = avatarID
        self.name = name
        self.size = size
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing / 2) {
            picture
                .frame(width: size, height: size)
                .background(Circle().fill(Color.token(.bgNightDeep)))
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.token(.marigold), lineWidth: Self.ringWidth))
                .accessibilityHidden(true)
            if let name {
                Text(verbatim: name)
                    .alebrijeFont(.caption)
                    .foregroundStyle(Color.token(.crema))
                    .lineLimit(1)
                    .frame(maxWidth: max(size, Metrics.pickerAvatarSize))
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var picture: some View {
        if let avatarID, let image = UIImage(named: avatarID) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            GhostMascot(floats: false)
                .padding(size * 0.1)
        }
    }
}

#Preview("Avatars") {
    HStack(alignment: .top, spacing: Metrics.itemSpacing * 2) {
        AvatarBubble(avatarID: "avatar_xolo", name: "Xóchitl", size: Metrics.pickerAvatarSize)
        AvatarBubble(avatarID: nil, name: "Invitado")
        AvatarBubble(avatarID: nil)
    }
    .contentColumn()
}
