import SwiftUI

/// One saved alebrije in the gallery (PDF §5 Screen 3): its thumbnail and name on a deep-navy card. VoiceOver
/// reads the name.
///
/// The thumbnail comes from the ``ThumbnailCache``, which reads the PNG off the main actor; until it's ready the
/// card shows a soft placeholder.
struct GalleryTile: View {
    private let alebrije: Alebrije
    @Environment(ThumbnailCache.self) private var thumbnails
    @Environment(Library.self) private var library

    /// Creates a tile.
    /// - Parameter alebrije: The saved alebrije.
    init(alebrije: Alebrije) {
        self.alebrije = alebrije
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: alebrije.name))
        .accessibilityAddTraits(.isImage)
        .task(id: alebrije.thumbnailPath) {
            await thumbnails.load(alebrije.thumbnailPath, from: library.files)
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
