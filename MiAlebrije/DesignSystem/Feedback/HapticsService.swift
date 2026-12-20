import UIKit

/// Plays the app's haptics (PDF §3): a light tap for buttons, a medium one for selecting a part, and the system
/// "success" pattern for saves. Devices without haptics (iPad) simply feel nothing.
@MainActor
final class HapticsService: HapticPlaying {
    /// What the device plays for an event.
    enum Output: Equatable, Sendable {
        /// An impact of a given strength.
        case impact(UIImpactFeedbackGenerator.FeedbackStyle)
        /// A notification pattern.
        case notification(UINotificationFeedbackGenerator.FeedbackType)
    }

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let notification = UINotificationFeedbackGenerator()

    /// The haptic for each event (PDF §3: ".light for taps, .medium for selecting a part, .success notification
    /// for saves").
    /// - Parameter event: What happened.
    /// - Returns: What the device plays.
    static func output(for event: HapticEvent) -> Output {
        switch event {
        case .tap: .impact(.light)
        case .select: .impact(.medium)
        case .success: .notification(.success)
        }
    }

    func play(_ event: HapticEvent) {
        switch Self.output(for: event) {
        case .impact(.medium): mediumImpact.impactOccurred()
        case .impact: lightImpact.impactOccurred()
        case .notification(let type): notification.notificationOccurred(type)
        }
    }
}
