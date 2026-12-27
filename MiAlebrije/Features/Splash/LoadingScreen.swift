import AlebrijeCore
import SwiftUI

/// Screen 1, Pantalla de carga (PDF §5 Screen 1): papel picado and the title, the hero alebrije breathing over a
/// warm glow, the loading bar, and a "¿Sabías que…?" fact while ``LoadingModel`` does the launch work.
///
/// No skip button. If the store can't be opened, the ghost says "¡Ups! Algo salió mal" with "Reintentar".
struct LoadingScreen: View {
    private let model: LoadingModel

    /// Creates the screen; it starts the model's work when it appears.
    /// - Parameter model: The launch work.
    init(model: LoadingModel) {
        self.model = model
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            TitleBanner("app.name", identifier: "loading.title")
            if model.phase == .failed {
                failure
            } else {
                Spacer(minLength: 0)
                AlebrijeView(config: Self.hero, pose: .standing, breathing: true)
                    .frame(maxWidth: Metrics.heroAlebrijeSize, maxHeight: Metrics.heroAlebrijeSize)
                    .accessibilityHidden(true)
                LoadingBar(fraction: model.progress.fraction)
                Spacer(minLength: 0)
                if let factKey = model.factKey {
                    FactCard(textKey: factKey)
                        .accessibilityIdentifier("loading.fact")
                }
            }
        }
        .padding(.horizontal, Metrics.screenMargin)
        .padding(.bottom, Metrics.screenMargin)
        .contentColumn(glowAt: .center)
        .task { await model.run() }
    }

    private var failure: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            Spacer()
            GhostMascot()
                .frame(width: Metrics.pickerAvatarSize * 1.5, height: Metrics.pickerAvatarSize * 1.5)
            Text("store.failed")
                .alebrijeFont(.title)
                .foregroundStyle(Color.token(.crema))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("store.failed")
            BigButton("store.retry", icon: "arrow.clockwise", meaning: .advance, identifier: "store.retry") {
                Task { await model.retry() }
            }
            Spacer()
        }
    }

    /// The hero: the catalog's default parts, painted in the brand's colors.
    private static var hero: AlebrijeConfig {
        let catalog = CatalogLoader.app
        var config = AlebrijeConfig(
            headID: catalog.defaultPartID(for: .head), bodyID: catalog.defaultPartID(for: .body),
            wingsID: catalog.defaultPartID(for: .wings), tailID: catalog.defaultPartID(for: .tail))
        let paint: [(PartSlot, String, String)] = [
            (.head, "base", "color_naranja_cempasuchil"), (.body, "base", "color_rosa_mexicano"),
            (.body, "belly", "color_amarillo"), (.wings, "base", "color_turquesa"), (.tail, "base", "color_morado"),
        ]
        for (part, region, color) in paint {
            config.regions[RegionKey(part: part, region: region)] = RegionStyle(colorID: color)
        }
        return config
    }
}

/// The loading bar (PDF §5 Screen 1): 70% of the width, 20 pt tall, a cream track with a marigold fill, and a
/// small calaverita riding the leading edge. VoiceOver reads it as a percentage.
private struct LoadingBar: View {
    let fraction: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * Metrics.loadingBarWidthFraction
            let filled = width * fraction
            ZStack(alignment: .leading) {
                Capsule().fill(Color.token(.crema))
                Capsule().fill(Color.token(.marigold))
                    .frame(width: max(Metrics.loadingBarHeight, filled))
                ArtLibrary.app.image("sticker_calaverita")?
                    .resizable()
                    .scaledToFit()
                    .frame(width: Metrics.loadingBarHeight * 1.6, height: Metrics.loadingBarHeight * 1.6)
                    .offset(x: max(0, filled - Metrics.loadingBarHeight * 0.8))
            }
            .frame(width: width, height: Metrics.loadingBarHeight)
            .frame(maxWidth: .infinity)
            .animation(reduceMotion ? nil : .easeOut(duration: Metrics.springDuration), value: fraction)
        }
        .frame(height: Metrics.loadingBarHeight * 1.6)
        .accessibilityElement()
        .accessibilityLabel(Text("loading.progress"))
        .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
        .accessibilityIdentifier("loading.bar")
    }
}
