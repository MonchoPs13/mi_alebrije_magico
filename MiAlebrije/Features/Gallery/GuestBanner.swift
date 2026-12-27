import SwiftUI

/// The guest's reminder at the top of the gallery (PDF §5 Screen 3, §7): "Eres invitado: tus alebrijes no se
/// guardan", with "Crear perfil", which opens "¡Crea tu perfil!" as a sheet.
struct GuestBanner: View {
    @Environment(Router.self) private var router

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            Text("guest.banner")
                .alebrijeFont(.caption)
                .foregroundStyle(Color.token(.bgNight))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("guest.banner")
            Spacer(minLength: 0)
            Button {
                router.present(.createProfile)
            } label: {
                Text("guest.createProfile")
                    .alebrijeFont(.button)
                    .lineLimit(1)
                    .padding(.horizontal, Metrics.itemSpacing)
                    .frame(minHeight: Metrics.minimumTouchTarget)
            }
            .buttonStyle(AlebrijeButtonStyle(meaning: .advance))
            .fixedSize()
            .accessibilityIdentifier("guest.createProfile")
        }
        .padding(Metrics.itemSpacing)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(.crema)))
    }
}
