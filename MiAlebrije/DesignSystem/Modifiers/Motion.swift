import SwiftUI

/// The app's motion (PDF §3 "Motion, sound and haptics"): springs of 0.3–0.5 s, a 2–3% idle "breathing" pulse
/// and a shake for "try again". Each one honors Reduce Motion (PDF §11): springs become instant, breathing
/// stops, and the shake becomes a short fade.
extension Animation {
    /// The app's spring (`Metrics.springDuration`, a gentle bounce). For `withAnimation`, use
    /// ``alebrije(reduceMotion:)`` so Reduce Motion is honored.
    static var alebrijeSpring: Animation {
        .spring(duration: Metrics.springDuration, bounce: 0.35)
    }

    /// The app's spring, or no animation under Reduce Motion.
    /// - Parameter reduceMotion: The `accessibilityReduceMotion` environment value.
    /// - Returns: The animation, or `nil`.
    static func alebrije(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : alebrijeSpring
    }
}

extension View {
    /// Animates changes to `value` with the app's spring; under Reduce Motion they happen instantly.
    /// - Parameter value: The value whose changes animate.
    /// - Returns: The view.
    func alebrijeSpring<Value: Equatable>(value: Value) -> some View {
        modifier(AlebrijeSpring(value: value))
    }

    /// The idle "breathing" of characters: a slow 2.5% scale pulse (PDF §3). Still under Reduce Motion.
    /// - Returns: The view.
    func breathing() -> some View {
        modifier(Breathing())
    }

    /// The ghost mascot's gentle float: up and down by 4 pt every 2.4 s. Still under Reduce Motion.
    /// - Returns: The view.
    func bobbing() -> some View {
        modifier(Bobbing())
    }

    /// Shakes the view sideways each time `trigger` changes, for "try again" feedback such as an empty name
    /// (PDF §5 Screen 2). Under Reduce Motion it fades briefly instead.
    /// - Parameter trigger: Any value that changes when the view should shake, such as a counter.
    /// - Returns: The view.
    func shake<Trigger: Equatable & Sendable>(trigger: Trigger) -> some View {
        modifier(Shake(trigger: trigger))
    }
}

private struct AlebrijeSpring<Value: Equatable>: ViewModifier {
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(Animation.alebrije(reduceMotion: reduceMotion), value: value)
    }
}

private struct Breathing: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds to breathe in (and the same to breathe out). Not in the PDF; slow enough to feel calm.
    private static var halfCycle: Double { 1.6 }

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            let halfCycle = Self.halfCycle
            content.phaseAnimator([false, true]) { view, isIn in
                view.scaleEffect(isIn ? Metrics.breathingScale : 1, anchor: .bottom)
            } animation: { _ in
                .easeInOut(duration: halfCycle)
            }
        }
    }
}

private struct Bobbing: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far it floats up and down, in points.
    private static var height: CGFloat { 4 }
    /// Seconds to float up (and the same to come down).
    private static var halfCycle: Double { 1.2 }

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            let height = Self.height
            let halfCycle = Self.halfCycle
            content.phaseAnimator([false, true]) { view, isUp in
                view.offset(y: isUp ? -height : height)
            } animation: { _ in
                .easeInOut(duration: halfCycle)
            }
        }
    }
}

private struct Shake<Trigger: Equatable & Sendable>: ViewModifier {
    let trigger: Trigger
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content.keyframeAnimator(initialValue: 1.0, trigger: trigger) { view, opacity in
                view.opacity(opacity)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0.35, duration: 0.12)
                    LinearKeyframe(1.0, duration: 0.25)
                }
            }
        } else {
            content.keyframeAnimator(initialValue: CGFloat.zero, trigger: trigger) { view, offset in
                view.offset(x: offset)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(-12, duration: 0.06)
                    LinearKeyframe(12, duration: 0.07)
                    LinearKeyframe(-9, duration: 0.07)
                    LinearKeyframe(9, duration: 0.07)
                    LinearKeyframe(-4, duration: 0.06)
                    LinearKeyframe(0, duration: 0.06)
                }
            }
        }
    }
}
