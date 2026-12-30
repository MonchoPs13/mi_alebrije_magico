import AlebrijeCore
import Observation

/// One option in Screen 5's tray: a paint, a pattern (or "Sin patrón"), a shine or a sticker
/// (PDF §5 Screen 5, SPEC-decorator §2.3).
enum DecoratorItem: Identifiable, Hashable {
    /// A paint color, by catalog ID.
    case paint(String)
    /// A pattern by catalog ID, or `nil` for "Sin patrón".
    case pattern(String?)
    /// A shine effect, by catalog ID.
    case shine(String)
    /// A sticker, by catalog ID.
    case sticker(String)

    /// The ID SwiftUI and the UI tests use, such as `paint.color_turquesa` or `pattern.none`.
    var id: String {
        switch self {
        case .paint(let id): "paint.\(id)"
        case .pattern(let id): "pattern.\(id ?? "none")"
        case .shine(let id): "shine.\(id)"
        case .sticker(let id): "sticker.\(id)"
        }
    }

    /// The display name's key in `Localizable.xcstrings`.
    var nameKey: String {
        switch self {
        case .paint(let id), .shine(let id), .sticker(let id): "catalog.\(id)"
        case .pattern(let id): id.map { "catalog.\($0)" } ?? "decorator.noPattern"
        }
    }

    /// A tool's options, in catalog order; patterns start with "Sin patrón".
    /// - Parameters:
    ///   - tool: The active tool.
    ///   - catalog: Where the options come from.
    /// - Returns: The options.
    static func items(for tool: DecorationTool, in catalog: Catalog) -> [DecoratorItem] {
        switch tool {
        case .paint: catalog.colors.map { .paint($0.id) }
        case .patterns: [.pattern(nil)] + catalog.patterns.map { .pattern($0.id) }
        case .shine: catalog.shines.map { .shine($0.id) }
        case .stickers: catalog.stickers.map { .sticker($0.id) }
        }
    }

    /// Whether this option is the one picked in its tool.
    /// - Parameter selection: What the child has picked.
    /// - Returns: `true` for the picked option.
    func isSelected(in selection: DecorationSelection) -> Bool {
        switch self {
        case .paint(let id): selection.colorID == id
        case .pattern(let id): selection.patternID == id
        case .shine(let id): selection.shineID == id
        case .sticker(let id): selection.stickerID == id
        }
    }
}

/// Screen 5's own state, apart from the draft: the active tool, what is picked in each tray, and the
/// "Siguiente →" hint (PDF §5 Screen 5, SPEC-decorator §2.3, §2.6).
///
/// ```swift
/// let model = DecoratorModel(catalog: catalog)   // Pintar, with the first paint picked
/// model.select(.paint("color_turquesa"))
/// if model.forward(hasDecoration: DecorationRules.hasDecoration(draft.config)) { router.next() }
/// ```
@MainActor
@Observable
final class DecoratorModel {
    /// The active tool; Pintar to start.
    var tool: DecorationTool = .paint
    /// What is picked in each tool's tray. Switching tools keeps every pick.
    private(set) var selection: DecorationSelection
    /// Whether the ghost is showing "¡Dale color a tu alebrije!".
    private(set) var isShowingHint = false

    /// Creates the model with the first item of each list picked, so a first tap always does something.
    /// - Parameter catalog: The content catalog.
    init(catalog: Catalog) {
        selection =
            DecorationSelection(firstOf: catalog)
            ?? DecorationSelection(colorID: "", patternID: nil, shineID: nil, stickerID: nil)
    }

    /// The options the tray shows for the active tool.
    /// - Parameter catalog: The content catalog.
    /// - Returns: The options.
    func items(in catalog: Catalog) -> [DecoratorItem] {
        DecoratorItem.items(for: tool, in: catalog)
    }

    /// Picks an option in its tool's tray. A paint also becomes the color patterns are drawn in.
    /// - Parameter item: The tapped option.
    func select(_ item: DecoratorItem) {
        switch item {
        case .paint(let id): selection.colorID = id
        case .pattern(let id): selection.patternID = id
        case .shine(let id): selection.shineID = id
        case .sticker(let id): selection.stickerID = id
        }
    }

    /// "Siguiente →" always works, but when nothing is decorated the first tap only shows the hint
    /// (PDF §5 Screen 5 "Behavior").
    /// - Parameter hasDecoration: Whether the draft has any decoration (`DecorationRules.hasDecoration`).
    /// - Returns: `true` when the screen should move on.
    func forward(hasDecoration: Bool) -> Bool {
        if hasDecoration || isShowingHint {
            isShowingHint = false
            return true
        }
        isShowingHint = true
        return false
    }

    /// Hides the hint, such as when the screen appears again or the child starts decorating.
    func hideHint() {
        isShowingHint = false
    }

    /// Whether the ghost is saying "¡Ya no caben más flores!" (for ``stickerLimitHintDuration`` after a 31st
    /// sticker was tried).
    private(set) var isShowingStickerLimit = false
    /// How long the sticker-limit message stays.
    static let stickerLimitHintDuration: Duration = .seconds(3)
    /// Counts limit messages, so an older one's timer doesn't hide a newer one.
    private var stickerLimitCount = 0

    /// Adds a sticker to the draft, or shows the limit message when it already has 30.
    /// - Parameters:
    ///   - sticker: The new sticker.
    ///   - draft: The draft being decorated.
    /// - Returns: Whether the sticker was added.
    @discardableResult
    func add(_ sticker: Sticker, to draft: AlebrijeDraft) -> Bool {
        do {
            try draft.apply(.addSticker(sticker))
            return true
        } catch {
            showStickerLimit()
            return false
        }
    }

    private func showStickerLimit() {
        isShowingStickerLimit = true
        stickerLimitCount += 1
        let count = stickerLimitCount
        Task { [weak self] in
            try? await Task.sleep(for: Self.stickerLimitHintDuration)
            guard let self, self.stickerLimitCount == count else { return }
            self.isShowingStickerLimit = false
        }
    }
}
