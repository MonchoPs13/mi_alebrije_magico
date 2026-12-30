import AlebrijeCore
import Foundation

/// What VoiceOver offers on Screen 5, so a child or parent can decorate without dragging (PDF §11,
/// SPEC-decorator §2.7).
///
/// - The canvas has one custom action per region for the active tool: "Pintar cabeza, hocico",
///   "Patrón en cuerpo, panza", "Brillo en cola, punta". Flores has none: tapping a tray sticker already places it.
/// - Each placed sticker reads "Calaverita en el cuerpo" and has the actions Agrandar, Achicar, Girar and Quitar.
enum DecoratorAccessibility {
    /// A canvas action: its spoken name and the region it decorates.
    struct RegionAction: Hashable, Identifiable {
        /// What VoiceOver reads, such as "Pintar cabeza, hocico".
        let name: String
        /// The region it decorates.
        let region: RegionKey

        var id: RegionKey { region }
    }

    /// What a placed sticker's custom actions do.
    enum StickerAction: CaseIterable, Identifiable {
        /// A quarter bigger, up to 2×.
        case bigger
        /// A fifth smaller, down to 0.5×.
        case smaller
        /// A twelfth of a turn clockwise.
        case turn
        /// Off the alebrije, like dropping it on the trash.
        case remove

        var id: Self { self }

        /// The action's name in `Localizable.xcstrings`.
        var nameKey: String {
            switch self {
            case .bigger: "a11y.sticker.bigger"
            case .smaller: "a11y.sticker.smaller"
            case .turn: "a11y.sticker.turn"
            case .remove: "a11y.sticker.remove"
            }
        }

        /// The pinch factor it applies.
        var magnification: Double {
            switch self {
            case .bigger: 1.25
            case .smaller: 0.8
            case .turn, .remove: 1
            }
        }

        /// The turn it applies, in radians.
        var angle: Double {
            self == .turn ? .pi / 6 : 0
        }
    }

    /// The canvas's custom actions for a tool: every region of every part on the creature, head first.
    /// - Parameters:
    ///   - tool: The active tool.
    ///   - alebrije: The creature on the canvas.
    /// - Returns: The actions; none for Flores.
    static func regionActions(for tool: DecorationTool, on alebrije: ResolvedAlebrije) -> [RegionAction] {
        guard let verbKey = verbKey(for: tool) else { return [] }
        let verb = localized(verbKey)
        return PartSlot.allCases.flatMap { slot -> [RegionAction] in
            guard let part = alebrije.part(for: slot) else { return [] }
            let partName = lowercasedFirst(localized(categoryKey(for: slot)))
            return part.regions.map { region in
                let regionName = lowercasedFirst(localized("region.\(region)"))
                return RegionAction(
                    name: String(format: verb, partName, regionName), region: RegionKey(part: slot, region: region))
            }
        }
    }

    /// A placed sticker's VoiceOver label: "Calaverita en el cuerpo".
    /// - Parameter sticker: The sticker.
    /// - Returns: The spoken label.
    static func stickerLabel(_ sticker: Sticker) -> String {
        String(
            format: localized("a11y.sticker"), localized("catalog.\(sticker.stickerID)"),
            localized("a11y.onPart.\(sticker.part.rawValue)"))
    }

    private static func verbKey(for tool: DecorationTool) -> String? {
        switch tool {
        case .paint: "a11y.action.paint"
        case .patterns: "a11y.action.pattern"
        case .shine: "a11y.action.shine"
        case .stickers: nil
        }
    }

    private static func categoryKey(for slot: PartSlot) -> String {
        "category.\(slot.rawValue)"
    }

    private static func lowercasedFirst(_ text: String) -> String {
        text.prefix(1).lowercased() + text.dropFirst()
    }

    private static func localized(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}
