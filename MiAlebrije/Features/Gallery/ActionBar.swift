import SwiftUI

/// What a child can do with the selected alebrije (PDF §5 Screen 3): "¡A Jugar!" (purple), "Editar" (green),
/// "Borrar" (red) and an X that clears the selection. It takes the place of the two pinned buttons, in two rows
/// of the same height, so nothing jumps.
struct ActionBar: View {
    private let onPlay: () -> Void
    private let onEdit: () -> Void
    private let onDelete: () -> Void
    private let onClose: () -> Void

    /// Creates the bar.
    /// - Parameters:
    ///   - onPlay: "¡A Jugar!".
    ///   - onEdit: "Editar".
    ///   - onDelete: "Borrar"; the screen asks before deleting.
    ///   - onClose: The X.
    init(
        onPlay: @escaping () -> Void, onEdit: @escaping () -> Void, onDelete: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.onPlay = onPlay
        self.onEdit = onEdit
        self.onDelete = onDelete
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing) {
            BigButton(
                "action.play", icon: "party.popper.fill", meaning: .play, identifier: "gallery.play", action: onPlay)
            HStack(spacing: Metrics.itemSpacing) {
                BigButton("gallery.edit", icon: "pencil", meaning: .advance, identifier: "gallery.edit", action: onEdit)
                BigButton(
                    "gallery.delete", icon: "trash.fill", meaning: .back, identifier: "gallery.delete", action: onDelete
                )
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .fontWeight(.bold)
                        .frame(width: Metrics.primaryButtonHeight, height: Metrics.primaryButtonHeight)
                }
                .buttonStyle(AlebrijeButtonStyle(fill: .bgNightDeep, shape: .circle))
                .foregroundStyle(Color.token(.crema))
                .accessibilityLabel(Text("gallery.deselect"))
                .accessibilityIdentifier("gallery.deselect")
            }
        }
    }
}
