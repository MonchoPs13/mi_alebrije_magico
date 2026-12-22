import AlebrijeCore
import SwiftUI

/// The app's temporary root: buttons to the developer screens, until `profiles-gallery` builds Screen 1
/// (SPEC-rendering §2.8). Then these screens stay reachable from debug builds only.
///
/// Labels are developer notes, so they aren't localized.
struct DeveloperHomeScreen: View {
    /// A developer screen.
    enum Destination: Hashable {
        /// Every design-system component.
        case showcase
        /// The renderer, by hand.
        case renderingLab
    }

    @State private var path: [Destination] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: Metrics.itemSpacing * 2) {
                TitleBanner("app.name", identifier: "home.title")
                DeveloperButton("Design showcase", fill: .turquesa, identifier: "home.showcase") {
                    path.append(.showcase)
                }
                DeveloperButton("Rendering lab", fill: .marigold, identifier: "home.lab") {
                    path.append(.renderingLab)
                }
                Spacer()
            }
            .padding(.horizontal, Metrics.screenMargin)
            .padding(.top, Metrics.screenMargin)
            .contentColumn()
            .navigationDestination(for: Destination.self) { destination in
                switch destination {
                case .showcase: DesignShowcaseScreen()
                case .renderingLab: RenderingLabScreen()
                }
            }
        }
    }
}

/// A full-width button with a developer label (not localized).
struct DeveloperButton: View {
    private let title: String
    private let fill: ColorToken
    private let identifier: String
    private let action: () -> Void

    /// Creates a button.
    /// - Parameters:
    ///   - title: The label, shown as written.
    ///   - fill: The surface color.
    ///   - identifier: The accessibility identifier, for UI tests.
    ///   - action: What happens on tap.
    init(_ title: String, fill: ColorToken, identifier: String, action: @escaping () -> Void) {
        self.title = title
        self.fill = fill
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .alebrijeFont(.button)
                .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight)
        }
        .buttonStyle(AlebrijeButtonStyle(fill: fill))
        .accessibilityIdentifier(identifier)
    }
}
