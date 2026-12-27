import AlebrijeCore
import SwiftData
import SwiftUI

/// Screen 2, Perfil Mágico (PDF §5 Screen 2): "¡Crea tu perfil!" when there are no profiles, otherwise
/// "¿Quién juega?" with a bubble per profile, most recently used first.
///
/// State A is ``CreateProfileForm``; State B is ``ProfilePicker``.
struct ProfileScreen: View {
    @Query(Queries.profiles) private var profiles: [Profile]
    /// The form that's up, once "+ Nuevo perfil" opened it or a profile was just created. Kept so the form stays
    /// during the confetti, after the new profile already makes the list non-empty.
    @State private var form: FormKind?

    private enum FormKind {
        case first, another
    }

    var body: some View {
        if let shown = form ?? (profiles.isEmpty ? .first : nil) {
            CreateProfileForm(
                context: shown == .first ? .firstProfile : .anotherProfile(back: { form = nil }),
                onCreate: { form = shown })
        } else {
            ProfilePicker(profiles: profiles, onNewProfile: { form = .another })
        }
    }
}
