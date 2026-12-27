import AlebrijeCore
import SwiftUI

/// The gallery's grid (PDF §5 Screen 3): a tile per saved alebrije, newest first. 2 columns on iPhone; on iPad 3
/// up to 900 pt of screen width and 4 beyond. With nothing saved it shows the empty state instead.
struct GalleryGrid: View {
    private let alebrijes: [Alebrije]
    private let screenWidth: CGFloat
    @Binding private var selection: GallerySelection
    private let pulseID: UUID?

    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Screen width up to which an iPad shows 3 columns.
    private static let threeColumnWidth: CGFloat = 900

    /// Creates the grid.
    /// - Parameters:
    ///   - alebrijes: The alebrijes, newest first.
    ///   - screenWidth: The screen's width, which picks the iPad column count.
    ///   - selection: The selected tile; a tap on a tile changes it, a tap on empty space clears it.
    ///   - pulseID: The alebrije just saved, whose tile pulses once.
    init(alebrijes: [Alebrije], screenWidth: CGFloat, selection: Binding<GallerySelection>, pulseID: UUID?) {
        self.alebrijes = alebrijes
        self.screenWidth = screenWidth
        _selection = selection
        self.pulseID = pulseID
    }

    var body: some View {
        if alebrijes.isEmpty {
            EmptyGallery()
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: Metrics.itemSpacing) {
                    ForEach(Array(alebrijes.enumerated()), id: \.element.id) { index, alebrije in
                        GalleryTile(
                            alebrije: alebrije, isSelected: selection.selectedID == alebrije.id,
                            pulses: alebrije.id == pulseID
                        )
                        .onTapGesture { selection.tap(alebrije.id) }
                        .accessibilityAction { selection.tap(alebrije.id) }
                        .accessibilityIdentifier("gallery.tile.\(index)")
                    }
                }
                .padding(.vertical, Metrics.itemSpacing)
            }
            .contentShape(Rectangle())
            .onTapGesture { selection.clear() }
            .scrollIndicators(.hidden)
            .accessibilityIdentifier("gallery.grid")
        }
    }

    private var columns: [GridItem] {
        let count =
            switch sizeClass {
            case .regular: screenWidth > Self.threeColumnWidth ? 4 : 3
            default: 2
            }
        return Array(repeating: GridItem(.flexible(), spacing: Metrics.itemSpacing), count: count)
    }
}

/// "¡Aún no tienes alebrijes! Crea uno para verlo aquí", with the ghost painter over sparkles.
private struct EmptyGallery: View {
    var body: some View {
        VStack(spacing: Metrics.itemSpacing * 2) {
            Spacer(minLength: 0)
            ZStack {
                Sparkles()
                GhostMascot()
                    .frame(width: Metrics.pickerAvatarSize * 1.4, height: Metrics.pickerAvatarSize * 1.4)
            }
            .frame(height: Metrics.pickerAvatarSize * 2)
            Text("gallery.empty")
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.crema))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("gallery.empty")
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// A few marigold and cream sparkles around the ghost; they twinkle unless Reduce Motion is on.
private struct Sparkles: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var twinkle = false

    /// Where each sparkle sits, as a share of the area, and its size as a share of the height.
    private static let spots: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (0.15, 0.2, 0.12), (0.85, 0.15, 0.09), (0.1, 0.75, 0.08), (0.9, 0.7, 0.13), (0.5, 0.05, 0.07),
        (0.7, 0.92, 0.08),
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(Self.spots.enumerated()), id: \.offset) { index, spot in
                Image(systemName: "sparkle")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Color.token(index.isMultiple(of: 2) ? .marigold : .crema))
                    .frame(width: proxy.size.height * spot.size)
                    .opacity(twinkle && index.isMultiple(of: 3) ? 0.3 : 1)
                    .position(x: proxy.size.width * spot.x, y: proxy.size.height * spot.y)
            }
        }
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.2).repeatForever()) { twinkle = true }
        }
    }
}
