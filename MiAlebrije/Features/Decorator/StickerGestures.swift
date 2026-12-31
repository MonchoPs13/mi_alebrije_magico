import SwiftUI
import UIKit

/// A placed sticker's drag, pinch and turn, read by UIKit's recognizers (SPEC-decorator §2.5).
///
/// SwiftUI's `SimultaneousGesture` of a drag, a pinch and a turn didn't always say when the fingers lifted:
/// after a pinch, neither `onEnded` nor a `@GestureState` reset came, so the change was never saved and the trash
/// stayed up. UIKit's recognizers always end, fail or are cancelled, so the sticker always finishes.
///
/// It's a clear view laid over the sticker's touch area. The three recognizers work at once. `onChange` gets
/// what they add up to since the fingers went down; one that stops early keeps its last value, so the sticker
/// doesn't jump when one finger lifts before the other. `onEnd` comes once, when the last one stops.
struct StickerGestures: UIViewRepresentable {
    /// How far the fingers have moved, pinched and turned the sticker since they went down.
    struct Change: Equatable {
        /// The fingers' movement, in points.
        var translation = CGSize.zero
        /// The pinch: 1 is the size the sticker started at.
        var magnification: CGFloat = 1
        /// The turn, in radians, clockwise.
        var rotation: Double = 0
    }

    /// The change so far, each time a finger moves.
    let onChange: (Change) -> Void
    /// The fingers lifted, or the system took the touch away.
    let onEnd: () -> Void

    /// Builds the clear view and its three recognizers.
    /// - Parameter context: The representable's context.
    /// - Returns: The view.
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        let action = #selector(Coordinator.update(_:))
        let recognizers: [UIGestureRecognizer] = [
            UIPanGestureRecognizer(target: context.coordinator, action: action),
            UIPinchGestureRecognizer(target: context.coordinator, action: action),
            UIRotationGestureRecognizer(target: context.coordinator, action: action),
        ]
        for recognizer in recognizers {
            recognizer.delegate = context.coordinator
            view.addGestureRecognizer(recognizer)
        }
        return view
    }

    /// Hands the newest callbacks to the coordinator.
    /// - Parameters:
    ///   - uiView: The clear view.
    ///   - context: The representable's context.
    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
    }

    /// Makes the recognizers' target.
    /// - Returns: The coordinator.
    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    /// The recognizers' target: adds up what they read and says when the last one stops.
    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// The view's newest values, for its callbacks.
        var parent: StickerGestures
        /// The change since the fingers went down.
        private var change = Change()
        /// The recognizers that began and haven't stopped yet.
        private var active: Set<ObjectIdentifier> = []

        /// Makes a target for a view's recognizers.
        /// - Parameter parent: The view.
        init(parent: StickerGestures) {
            self.parent = parent
        }

        /// One recognizer's new state.
        /// - Parameter recognizer: The pan, pinch or rotation recognizer.
        @objc func update(_ recognizer: UIGestureRecognizer) {
            let id = ObjectIdentifier(recognizer)
            switch recognizer.state {
            case .began, .changed:
                active.insert(id)
                read(recognizer)
                parent.onChange(change)
            case .ended, .cancelled, .failed:
                // One that never began (a turn during a plain drag) has nothing to finish.
                guard active.remove(id) != nil, active.isEmpty else { return }
                change = Change()
                parent.onEnd()
            default:
                break
            }
        }

        /// Copies a recognizer's value into the change.
        /// - Parameter recognizer: The pan, pinch or rotation recognizer.
        private func read(_ recognizer: UIGestureRecognizer) {
            switch recognizer {
            case let pan as UIPanGestureRecognizer:
                // In the window's points, which don't move or grow with the sticker.
                let moved = pan.translation(in: nil)
                change.translation = CGSize(width: moved.x, height: moved.y)
            case let pinch as UIPinchGestureRecognizer:
                change.magnification = pinch.scale
            case let turn as UIRotationGestureRecognizer:
                change.rotation = Double(turn.rotation)
            default:
                break
            }
        }

        /// The sticker's three recognizers work together; others aren't affected.
        /// - Parameters:
        ///   - gestureRecognizer: One recognizer.
        ///   - otherGestureRecognizer: Another.
        /// - Returns: Whether both are on this sticker.
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            gestureRecognizer.view === otherGestureRecognizer.view
        }
    }
}
