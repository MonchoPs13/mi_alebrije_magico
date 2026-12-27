import SwiftUI
import UIKit

/// One saved alebrije in the gallery (PDF §5 Screen 3): its thumbnail and name on a deep-navy card. VoiceOver
/// reads the name.
///
/// The thumbnail comes from the ``ThumbnailCache``, which reads the PNG off the main actor; until it's ready the
/// card shows a soft placeholder. A selected tile lifts with a marigold ring; the last saved one pulses once.
struct GalleryTile: View {
    private let alebrije: Alebrije
    private let isSelected: Bool
    private let pulses: Bool
    @Environment(ThumbnailCache.self) private var thumbnails
    @Environment(Library.self) private var library
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = 0

    /// Creates a tile.
    /// - Parameters:
    ///   - alebrije: The saved alebrije.
    ///   - isSelected: Whether it's the selected tile.
    ///   - pulses: Whether it was just saved, so it pulses once as the gallery appears.
    init(alebrije: Alebrije, isSelected: Bool = false, pulses: Bool = false) {
        self.alebrije = alebrije
        self.isSelected = isSelected
        self.pulses = pulses
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing / 2) {
            thumbnail
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: Metrics.cornerRadius / 2, style: .continuous))
            Text(verbatim: alebrije.name)
                .alebrijeFont(.caption)
                .foregroundStyle(Color.token(.crema))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(Metrics.tileInset)
        .background(
            RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                .fill(Color.token(.bgNightDeep))
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                    .strokeBorder(Color.token(.marigold), lineWidth: Metrics.selectionRingWidth)
            }
        }
        .scaleEffect(isSelected ? Metrics.selectedCategoryScale : 1)
        .offset(y: isSelected ? -Metrics.buttonEdgeDepth : 0)
        .alebrijeSpring(value: isSelected)
        .keyframeAnimator(initialValue: CGFloat(1), trigger: pulse) { view, scale in
            view.scaleEffect(scale)
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(Metrics.selectedAvatarScale, duration: Metrics.springDuration)
                SpringKeyframe(1, duration: Metrics.springDuration)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: alebrije.name))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .task(id: alebrije.thumbnailPath) {
            await thumbnails.load(alebrije.thumbnailPath, from: library.files)
        }
        .onAppear {
            if pulses && !reduceMotion { pulse += 1 }
        }
    }

    @ViewBuilder private var thumbnail: some View {
        if let image = thumbnails.image(for: alebrije.thumbnailPath) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            Color.token(.bgNight)
        }
    }
}
