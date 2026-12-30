import AlebrijeCore
import SwiftUI

/// Screen 5's canvas: the creature De pie, painted where the child taps (PDF §5 Screen 5 "Interaction model",
/// §6 "On tap", SPEC-decorator §2.4).
///
/// A tap finds the region under the finger (`RegionHitTester`) and applies the active tool through
/// `AlebrijeDraft.apply`, so every change can be undone:
/// - **Pintar** fills the region, with a ``PaintSplash``, the `splash` sound and a light haptic;
/// - **Patrones** draws the picked pattern in the last paint ("Sin patrón" removes it), with `splash`;
/// - **Brillo** turns the picked shine on or off, with `sparkle`.
///
/// Empty space, a bare outline, and any tap while Flores is active do nothing. The masks are built away from the
/// main thread when the screen appears or a part changes, so the first tap doesn't wait for them.
///
/// VoiceOver reads the creature ("Alebrije: cabeza Jaguar, …") and, as its value, a summary of the decoration
/// ("3 partes decoradas, 2 flores"). UI tests find it by that label and tap fractions of its frame, which is
/// exactly the artboard.
struct DecoratorCanvas: View {
    /// The draft being decorated.
    let draft: AlebrijeDraft
    /// The active tool and picks.
    let model: DecoratorModel

    /// A splash playing at a point.
    private struct Splash: Equatable {
        let id = UUID()
        let location: CGPoint
        let color: Color
    }

    /// The parts that decide which masks a tap needs; the masks are prepared again when they change.
    private struct PartsKey: Equatable {
        let headID: String
        let bodyID: String
        let wingsID: String?
        let tailID: String
    }

    /// The pose Screen 5 draws.
    private static let pose = Pose.standing
    /// A splash's size, as a fraction of the canvas's side.
    private static let splashSize: CGFloat = 0.35

    @Environment(\.catalog) private var catalog
    @Environment(\.soundPlayer) private var sound
    @Environment(\.hapticPlayer) private var haptics
    @State private var side: CGFloat = 0
    @State private var splash: Splash?

    var body: some View {
        let config = draft.config
        let alebrije = catalog.resolve(config)
        // No identifier on the drawing: see `AlebrijeView`. Taps go to a plain overlay exactly the size of the
        // artboard, so a tap's location is a fraction of it.
        AlebrijeView(config: config, pose: Self.pose, accessibilityValue: Self.summary(of: config))
            .overlay {
                Color.clear
                    .contentShape(Rectangle())
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.width
                    } action: {
                        side = $0
                    }
                    .onTapGesture(coordinateSpace: .local) { location in tap(at: location, alebrije: alebrije) }
                    .accessibilityHidden(true)
            }
            .overlay {
                if let splash {
                    PaintSplash(color: splash.color)
                        .id(splash.id)
                        .frame(width: side * Self.splashSize, height: side * Self.splashSize)
                        .position(splash.location)
                }
            }
            .task(
                id: PartsKey(
                    headID: config.headID, bodyID: config.bodyID, wingsID: config.wingsID, tailID: config.tailID)
            ) {
                await MaskCache.shared.prepare(for: alebrije, pose: Self.pose)
            }
            .task(id: splash?.id) {
                // Take the splash away once it has played, so its timeline stops redrawing.
                guard splash != nil else { return }
                do {
                    try await Task.sleep(for: PaintSplash.duration)
                    splash = nil
                } catch {
                    // A newer splash replaced this one; it clears itself.
                }
            }
    }

    /// Applies the active tool to the region under a tap, with its splash, sound and haptic.
    /// - Parameters:
    ///   - location: The tap, in the canvas's coordinates.
    ///   - alebrije: The resolved design on the canvas.
    private func tap(at location: CGPoint, alebrije: ResolvedAlebrije) {
        guard
            let region = RegionHitTester.region(at: location, side: side, in: alebrije, pose: Self.pose),
            let change = DecorationRules.change(for: model.tool, selection: model.selection, region: region)
        else { return }
        // Fills, patterns and shines never throw; only a 31st sticker does.
        try? draft.apply(change)
        switch model.tool {
        case .paint:
            let color = catalog.color(model.selection.colorID).map { Color.content($0.rgba) } ?? .unpainted
            splash = Splash(location: location, color: color)
            sound?.play(.splash)
            haptics?.play(.tap)
        case .patterns:
            sound?.play(.splash)
            haptics?.play(.tap)
        case .shine:
            sound?.play(.sparkle)
            haptics?.play(.tap)
        case .stickers:
            break
        }
    }

    /// The canvas's VoiceOver value: "Sin decorar", or "3 partes decoradas, 2 flores".
    /// - Parameter config: The design.
    /// - Returns: The spoken summary.
    static func summary(of config: AlebrijeConfig) -> String {
        let regions = DecorationRules.decoratedRegionCount(config)
        let stickers = config.stickers.count
        guard regions > 0 || stickers > 0 else { return localized("a11y.noDecoration") }
        var parts: [String] = []
        if regions > 0 {
            parts.append(String.localizedStringWithFormat(localized("a11y.decoratedRegions"), regions))
        }
        if stickers > 0 {
            parts.append(String.localizedStringWithFormat(localized("a11y.stickerCount"), stickers))
        }
        return parts.joined(separator: ", ")
    }

    private static func localized(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}
