import AlebrijeCore
import SwiftUI

extension View {
    /// Draws the ``ToastCenter``'s current toast at the top of this view. Apply it once, at the app root, below
    /// `.environment(toastCenter)`. Without a toast center in the environment it does nothing.
    /// - Returns: The view with the toast layer.
    func toastOverlay() -> some View {
        modifier(ToastOverlay())
    }
}

private struct ToastOverlay: ViewModifier {
    @Environment(ToastCenter.self) private var center: ToastCenter?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let center, let toast = center.current {
                    ToastView(toast: toast) { center.performAction() }
                        .frame(maxWidth: Metrics.contentColumnMaxWidth)
                        .padding(.horizontal, Metrics.screenMargin)
                        .padding(.top, Metrics.itemSpacing)
                        .id(toast.id)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(
                Animation.alebrije(reduceMotion: reduceMotion) ?? .easeInOut(duration: 0.2),
                value: center?.current?.id
            )
    }
}

/// The toast itself: a cream pill with a check, the message in navy and the optional button.
private struct ToastView: View {
    let toast: Toast
    let performAction: () -> Void

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.token(.verdeAvanzar))
                .accessibilityHidden(true)
            Text(LocalizedStringKey(toast.messageKey))
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.bgNight))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("toast.message")
            if let action = toast.action {
                Button(action: performAction) {
                    Text(LocalizedStringKey(action.titleKey))
                        .alebrijeFont(.caption)
                        .lineLimit(1)
                        // Kept on one line in a fixed-size button, so it stops growing before it crowds out the message.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .padding(.horizontal, Metrics.itemSpacing)
                        .frame(minHeight: Metrics.minimumTouchTarget)
                }
                .buttonStyle(AlebrijeButtonStyle(meaning: .photos))
                .fixedSize()
                .accessibilityIdentifier("toast.action")
            }
        }
        .padding(.horizontal, Metrics.itemSpacing * 1.5)
        .padding(.vertical, Metrics.itemSpacing)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(.crema))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        )
        .accessibilityElement(children: .contain)
    }
}

#Preview("Toast") {
    let center = ToastCenter()
    return VStack {
        Button {
            center.show("toast.photoSaved", action: ToastAction(titleKey: "toast.viewPhotos") {})
        } label: {
            Text(verbatim: "Show")
        }
    }
    .contentColumn()
    .environment(center)
    .toastOverlay()
}
