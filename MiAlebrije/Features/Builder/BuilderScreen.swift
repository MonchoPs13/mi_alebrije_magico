import AlebrijeCore
import SwiftUI

/// Screen 4, ¡Arma tu Alebrije! (PDF §5 Screen 4, SPEC-builder §2.3): the first workshop step, where the child
/// picks a head, a body, wings and a tail.
///
/// From the top: the workshop top bar, the title with papel picado and calaveritas, the breathing preview of
/// the draft, and "Siguiente →" (there is no "Anterior" on the first step).
struct BuilderScreen: View {
    @Environment(Router.self) private var router

    var body: some View {
        WorkshopFrame(
            onBack: nil, forward: .next, onForward: { router.next() },
            content: { draft in
                VStack(spacing: Metrics.itemSpacing) {
                    TitleBanner("builder.title", decorations: .calaveritas, identifier: "builder.title")
                        .layoutPriority(1)
                    // The preview takes the room the other rows leave, up to about 40% of the screen. VoiceOver reads
                    // its parts ("Alebrije: cabeza Jaguar, …"); UI tests find it by that label.
                    AlebrijeView(config: draft.config, pose: .standing, breathing: true)
                        .frame(maxWidth: .infinity, maxHeight: Metrics.builderPreviewMaxHeight)
                        .frame(maxHeight: .infinity)
                }
            })
    }
}
