import SwiftUI

/// Screen 1, Pantalla de carga (PDF §5 Screen 1): the brand while the app gets ready.
///
/// For now it shows the title and runs the launch work it's given. PG4 adds the papel picado, the hero
/// alebrije, the progress bar, the fact and the 3 s minimum.
struct LoadingScreen: View {
    private let work: () async -> Void

    /// Creates the screen.
    /// - Parameter work: The launch work; the root moves on when it returns.
    init(work: @escaping () async -> Void) {
        self.work = work
    }

    var body: some View {
        VStack {
            Spacer()
            TitleBanner("app.name", identifier: "loading.title")
            Spacer()
        }
        .padding(.horizontal, Metrics.screenMargin)
        .contentColumn(glowAt: .center)
        .task { await work() }
    }
}
