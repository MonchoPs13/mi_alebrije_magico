import AlebrijeCore
import SwiftUI

/// One placed sticker on Screen 5's canvas, which the child drags, pinches (0.5× to 2×) and turns with two
/// fingers, all at once (PDF §5 Screen 5 "Stickers", SPEC-decorator §2.5).
///
/// While the fingers move, the sticker follows them here, in the view, and reports its center so the canvas
/// can show and open the trash. Nothing touches the draft until the fingers lift; then `onEnd` gets the final
/// placement, and the canvas turns it into one `updateSticker` (one undo step) or a removal. If the canvas does
/// nothing (the sticker ended off the creature), the sticker snaps back where it was.
///
/// The touch area is at least ``Metrics/minimumTouchTarget`` square, even when the sticker is drawn smaller.
/// VoiceOver reads it as "Calaverita en el cuerpo", with the actions Agrandar, Achicar, Girar and Quitar.
struct StickerView: View {
    /// The sticker.
    let sticker: Sticker
    /// Where it shows on the canvas before any gesture.
    let placement: CanvasPlacement
    /// The canvas, for the sticker's size limits.
    let canvas: StickerCanvas
    /// The canvas's side, in points.
    let side: CGFloat
    /// What VoiceOver reads.
    let label: String
    /// The accessibility identifier, for UI tests.
    let identifier: String
    /// The sticker's center on the canvas, in points, while it's moving; `nil` when the fingers lift.
    let onMove: (CGPoint?) -> Void
    /// The placement when the fingers lift.
    let onEnd: (CanvasPlacement) -> Void
    /// A VoiceOver action: Agrandar, Achicar, Girar or Quitar.
    let onAction: (DecoratorAccessibility.StickerAction) -> Void

    @State private var translation = CGSize.zero
    @State private var magnification: CGFloat = 1
    @State private var angle = Angle.zero
    @State private var isMoving = false
    /// True while the fingers are down. SwiftUI resets it both when the gesture ends and when it's cancelled,
    /// unlike `onEnded`, which a combined pinch and turn doesn't always call; the change is saved when it resets.
    @GestureState private var isTouching = false

    var body: some View {
        let shown = livePlacement
        let size = shown.size * side
        let touch = max(size, Metrics.minimumTouchTarget)
        Group {
            if let image = ArtLibrary.app.image(sticker.stickerID) {
                image.resizable().scaledToFit()
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.radians(shown.rotation))
        .frame(width: touch, height: touch)
        .contentShape(Rectangle())
        .scaleEffect(isMoving ? Metrics.selectedCategoryScale : 1)
        .gesture(gesture)
        .onChange(of: isTouching) { _, touching in
            if !touching { finish() }
        }
        .position(shown.center.cgPoint(side: side))
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier(identifier)
        .accessibilityActions {
            ForEach(DecoratorAccessibility.StickerAction.allCases) { action in
                Button(LocalizedStringKey(action.nameKey)) { onAction(action) }
            }
        }
    }

    /// Where the sticker shows now: before a gesture, or as the fingers have moved it.
    private var livePlacement: CanvasPlacement {
        guard side > 0 else { return placement }
        return canvas.adjusted(
            placement, part: sticker.part,
            translation: NormalizedPoint(x: translation.width / side, y: translation.height / side),
            magnification: magnification, angle: angle.radians)
    }

    /// Drag, pinch and turn together. A part that stops early keeps its last value, so the sticker doesn't jump
    /// when one finger lifts before the other.
    private var gesture: some Gesture {
        SimultaneousGesture(DragGesture(minimumDistance: 1), SimultaneousGesture(MagnifyGesture(), RotateGesture()))
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                if let drag = value.first { translation = drag.translation }
                if let pinch = value.second?.first { magnification = pinch.magnification }
                if let turn = value.second?.second { angle = turn.rotation }
                isMoving = true
                onMove(livePlacement.center.cgPoint(side: side))
            }
            .onEnded { _ in finish() }
    }

    /// The fingers lifted (or the system took the touch away): hands the final placement to the canvas once, and
    /// goes back to showing the stored sticker.
    private func finish() {
        guard isMoving else { return }
        let final = livePlacement
        isMoving = false
        translation = .zero
        magnification = 1
        angle = .zero
        onMove(nil)
        onEnd(final)
    }
}

/// The trash can at the canvas's bottom-left corner while a placed sticker is dragged; dropping the sticker on
/// it removes it (PDF §5 Screen 5: "drag to trash to remove"). It opens, bigger and with its lid off, when the
/// sticker is over it. It ignores touches: the sticker's own gesture decides.
struct StickerTrash: View {
    /// Whether the dragged sticker is over the can.
    let isOpen: Bool

    var body: some View {
        Image(systemName: isOpen ? "trash.slash.fill" : "trash.fill")
            .alebrijeFont(.title)
            .foregroundStyle(Color.token(.crema))
            .frame(width: Metrics.secondaryButtonSize, height: Metrics.secondaryButtonSize)
            .background(Circle().fill(Color.token(.rojoRegresar)))
            .scaleEffect(isOpen ? 1.25 : 1)
            .alebrijeSpring(value: isOpen)
            .allowsHitTesting(false)
            .accessibilityElement()
            .accessibilityLabel(Text("decorator.trash"))
            .accessibilityIdentifier("decorator.trash")
    }
}
