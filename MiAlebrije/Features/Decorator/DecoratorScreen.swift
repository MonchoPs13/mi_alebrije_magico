import AlebrijeCore
import SwiftUI

/// Screen 5, ¡A decorar! (PDF §5 Screen 5, SPEC-decorator §2.3): the second workshop step, where the child
/// paints the creature and adds flowers.
///
/// From the top: the workshop top bar, the title with papel picado, the canvas (the creature De pie, with
/// Deshacer and Borrar todo in its top-right corner), the tray for the active tool with the picked option's
/// name under it, the four tools, and "← Anterior" / "Siguiente →".
///
/// "Siguiente →" always works, but with nothing decorated the first tap only shows the ghost's hint
/// "¡Dale color a tu alebrije!". Borrar todo asks first and keeps the parts; it can be undone.
struct DecoratorScreen: View {
    @Environment(\.catalog) private var catalog

    var body: some View {
        DecoratorContent(catalog: catalog)
    }
}

/// Screen 5's content, made once per visit with the catalog so its `DecoratorModel` exists from the first frame.
private struct DecoratorContent: View {
    /// A tool button: its tool, label, icon and color (PDF §5 Screen 5).
    private struct Tool: Identifiable {
        let tool: DecorationTool
        let titleKey: LocalizedStringKey
        let icon: String
        let color: ColorToken

        var id: DecorationTool { tool }
    }

    /// Pintar (pink), Patrones (turquoise), Brillo (marigold), Flores (purple). The icons are SF Symbols until
    /// the illustrated ones arrive.
    private static let tools = [
        Tool(tool: .paint, titleKey: "tool.paint", icon: "paintbrush.pointed.fill", color: .rosaMexicano),
        Tool(tool: .patterns, titleKey: "tool.patterns", icon: "circle.hexagongrid.fill", color: .turquesa),
        Tool(tool: .shine, titleKey: "tool.shine", icon: "sparkles", color: .marigold),
        Tool(tool: .stickers, titleKey: "tool.stickers", icon: "camera.macro", color: .moradoJugar),
    ]

    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.hapticPlayer) private var haptics
    @Environment(\.soundPlayer) private var sound
    @Environment(\.catalog) private var catalog
    @State private var model: DecoratorModel
    @State private var confirmingClear = false

    /// Creates the content.
    /// - Parameter catalog: The content catalog, for the opening picks.
    init(catalog: Catalog) {
        _model = State(initialValue: DecoratorModel(catalog: catalog))
    }

    var body: some View {
        WorkshopFrame(
            onBack: { router.back() }, forward: .next, onForward: { forward() },
            content: { draft in
                GeometryReader { geometry in
                    rows(draft, model: model, isShort: geometry.size.height < Metrics.decoratorShortHeight)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
                .alert("decorator.clear.title", isPresented: $confirmingClear) {
                    Button("decorator.clear.confirm", role: .destructive) {
                        // Borrar todo never throws; only a 31st sticker does.
                        try? draft.apply(.clearDecoration)
                    }
                    Button("decorator.clear.cancel", role: .cancel) {}
                }
            }
        )
        .onAppear { model.hideHint() }
    }

    /// The screen's rows, top to bottom. When the room for them is short (the iPhone SE), the title leaves out its
    /// papel picado so the canvas gets about 60 pt more.
    private func rows(_ draft: AlebrijeDraft, model: DecoratorModel, isShort: Bool) -> some View {
        VStack(spacing: Metrics.itemSpacing) {
            TitleBanner("decorator.title", showsPapelPicado: !isShort, identifier: "decorator.title")
                .layoutPriority(1)
            canvas(draft, model: model)
            DecoratorTray(model: model, visibleCount: sizeClass == .regular ? 6 : 3) { item in
                pick(item, draft: draft)
            }
            .id(model.tool)
            .layoutPriority(1)
            toolButtons(model)
                .layoutPriority(1)
        }
    }

    /// The creature De pie (``DecoratorCanvas``, where taps paint), about 40% of the screen at most, without
    /// breathing so a tap lands where the child sees it, with Deshacer and Borrar todo in a column at its top right. The column sits beside the creature,
    /// not over it, so the buttons never hide a part (on the iPhone SE the canvas is only about 170 pt tall).
    /// VoiceOver reads the creature's parts ("Alebrije: cabeza Jaguar, …"); UI tests find it by that label.
    private func canvas(_ draft: AlebrijeDraft, model: DecoratorModel) -> some View {
        HStack(alignment: .top, spacing: Metrics.itemSpacing / 2) {
            DecoratorCanvas(draft: draft, model: model)
                .frame(maxWidth: .infinity, maxHeight: Metrics.decoratorCanvasMaxHeight)
            VStack(alignment: .trailing, spacing: Metrics.itemSpacing / 2) {
                RoundLabeledButton(
                    "action.undo", icon: "arrow.uturn.backward", color: .moradoJugar, labelPosition: .leading,
                    identifier: "decorator.undo",
                    action: {
                        draft.undo()
                        sound?.play(.pop)
                    }
                )
                .disabled(!draft.canUndo)
                RoundLabeledButton(
                    "action.clearAll", icon: "trash", color: .rojoRegresar, labelPosition: .leading,
                    identifier: "decorator.clearAll", action: { confirmingClear = true }
                )
                .disabled(!DecorationRules.hasDecoration(draft.config))
            }
        }
        .frame(maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if model.isShowingStickerLimit {
                GhostTip("decorator.hint.stickerLimit", identifier: "decorator.hint.stickerLimit")
                    .transition(.opacity)
            } else if model.isShowingHint {
                GhostTip("decorator.hint.paint", identifier: "decorator.hint")
                    .transition(.opacity)
            }
        }
    }

    private func toolButtons(_ model: DecoratorModel) -> some View {
        HStack(spacing: Metrics.itemSpacing) {
            ForEach(Self.tools) { item in
                CategoryButton(
                    item.titleKey, icon: item.icon, color: item.color, isSelected: model.tool == item.tool,
                    identifier: "decorator.tool.\(item.tool.rawValue)",
                    action: {
                        model.tool = item.tool
                        haptics?.play(.select)
                    })
            }
        }
    }

    /// A tray item was tapped: it becomes the pick, and a sticker also drops onto the middle of the body.
    private func pick(_ item: DecoratorItem, draft: AlebrijeDraft) {
        model.select(item)
        guard case .sticker(let stickerID) = item else {
            haptics?.play(.tap)
            return
        }
        let sticker = StickerPlacement.tapped(stickerID, on: catalog.resolve(draft.config))
        if model.add(sticker, to: draft) {
            sound?.play(.stamp)
            haptics?.play(.tap)
        }
    }

    /// "Siguiente →": on to Screen 6, unless nothing is decorated and the hint hasn't been shown yet.
    private func forward() {
        guard let draft = session.draft else { return }
        if model.forward(hasDecoration: DecorationRules.hasDecoration(draft.config)) {
            router.next()
        }
    }
}
