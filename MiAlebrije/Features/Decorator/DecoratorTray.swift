import AlebrijeCore
import SwiftUI

/// Screen 5's tray (SPEC-decorator §2.3): the shared `OptionTray` with the active tool's options as pictures,
/// and the selected option's name on a line under it. Names at 17 pt don't fit under every picture on the
/// iPhone SE, so only the selected one is written out; VoiceOver reads every name (SPEC-decorator open question 1).
///
/// ```swift
/// DecoratorTray(model: model, visibleCount: 3) { item in model.select(item) }
///     .id(model.tool)
/// ```
///
/// Give it `.id(tool)` so a new tool gets a fresh tray (see `OptionTray`).
struct DecoratorTray: View {
    private let model: DecoratorModel
    private let visibleCount: Int
    private let onPick: (DecoratorItem) -> Void

    @Environment(\.catalog) private var catalog

    /// Creates the tray.
    /// - Parameters:
    ///   - model: Screen 5's state: the tool and what's picked.
    ///   - visibleCount: How many options fit at once: 3 on iPhone, 6 on iPad.
    ///   - onPick: Called with the tapped option.
    init(model: DecoratorModel, visibleCount: Int, onPick: @escaping (DecoratorItem) -> Void) {
        self.model = model
        self.visibleCount = visibleCount
        self.onPick = onPick
    }

    var body: some View {
        let items = model.items(in: catalog)
        let selected = items.first { $0.isSelected(in: model.selection) }
        VStack(spacing: Metrics.itemSpacing / 3) {
            OptionTray(
                items: items,
                selectedIndex: items.firstIndex { $0.isSelected(in: model.selection) },
                visibleCount: visibleCount,
                identifier: "decorator"
            ) { item in
                DecoratorItemCard(
                    item: item, isSelected: item.isSelected(in: model.selection),
                    patternColor: patternColor
                ) {
                    onPick(item)
                }
            }
            Text(LocalizedStringKey(selected?.nameKey ?? " "))
                .alebrijeFont(.caption)
                .foregroundStyle(Color.token(.crema))
                .lineLimit(1)
                // The cards already read their names; this line is for sighted children.
                .accessibilityHidden(true)
                .accessibilityIdentifier("decorator.selectedName")
        }
    }

    /// The color patterns are drawn in: the last paint chosen.
    private var patternColor: Color {
        catalog.color(model.selection.colorID).map { Color.content($0.rgba) } ?? .unpainted
    }
}

/// A square card in Screen 5's tray: a paint pot, a pattern swatch in the current paint, a shine, or a sticker.
/// The selected one has a marigold ring and a check mark, and reads as selected.
private struct DecoratorItemCard: View {
    let item: DecoratorItem
    let isSelected: Bool
    let patternColor: Color
    let action: () -> Void

    @Environment(\.catalog) private var catalog

    var body: some View {
        Button(action: action) {
            picture
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: Metrics.trayPictureMaxHeight)
                .padding(Metrics.tileInset)
                .background(
                    RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                        .fill(Color.token(.bgNight))
                )
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Metrics.cornerRadius, style: .continuous)
                            .strokeBorder(Color.token(.marigold), lineWidth: Metrics.selectionRingWidth)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .alebrijeFont(.body)
                            .foregroundStyle(Color.token(.marigold), Color.token(.bgNightDeep))
                            .accessibilityHidden(true)
                    }
                }
        }
        .buttonStyle(.plain)
        .modifier(StickerDrag(item: item))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("decorator.item.\(item.id)")
    }

    /// The VoiceOver label: "Pintura rosa mexicano" for a paint (the name starts lowercase in the sentence,
    /// PDF §11), the plain name otherwise.
    private var label: String {
        let name = Self.localized(item.nameKey)
        guard case .paint = item else { return name }
        return String(format: Self.localized("a11y.paint"), name.prefix(1).lowercased() + name.dropFirst())
    }

    @ViewBuilder private var picture: some View {
        switch item {
        case .paint(let id):
            Circle()
                .fill(catalog.color(id).map { Color.content($0.rgba) } ?? .unpainted)
                .overlay(Circle().strokeBorder(Color.token(.crema), lineWidth: Metrics.selectionRingWidth / 2))
        case .pattern(let id):
            PatternSwatch(patternID: id, color: patternColor)
        case .shine(let id):
            Canvas { context, size in
                let side = min(size.width, size.height)
                let artboard = CGRect(x: 0, y: 0, width: side, height: side)
                context.clip(to: Path(ellipseIn: artboard))
                context.fill(Path(ellipseIn: artboard), with: .color(.unpainted))
                Shine.draw(id, in: context, artboard: artboard, time: nil)
            }
        case .sticker(let id):
            if let image = ArtLibrary.app.image(id) {
                image.resizable().scaledToFit()
            } else {
                Image(systemName: "questionmark.circle").resizable().scaledToFit()
                    .foregroundStyle(Color.token(.crema))
            }
        }
    }

    private static func localized(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}

/// A pattern on a white circle, tinted in the current paint; "Sin patrón" is a crossed circle.
private struct PatternSwatch: View {
    let patternID: String?
    let color: Color

    var body: some View {
        if let patternID, let tile = ArtLibrary.app.image(patternID) {
            Circle()
                .fill(Color.unpainted)
                .overlay {
                    tile.renderingMode(.template).resizable().scaledToFill()
                        .foregroundStyle(color)
                }
                .clipShape(Circle())
        } else {
            Image(systemName: "xmark.circle")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color.token(.crema))
        }
    }
}

/// Lets a sticker card be dragged onto the canvas (PDF §5 Screen 5: "drag stickers onto the alebrije"); other
/// cards aren't draggable. The canvas accepts the sticker's catalog ID.
private struct StickerDrag: ViewModifier {
    let item: DecoratorItem

    func body(content: Content) -> some View {
        if case .sticker(let stickerID) = item {
            content.draggable(stickerID) {
                ArtLibrary.app.image(stickerID)?
                    .resizable()
                    .scaledToFit()
                    .frame(width: Metrics.trayPictureMaxHeight, height: Metrics.trayPictureMaxHeight)
            }
        } else {
            content
        }
    }
}
