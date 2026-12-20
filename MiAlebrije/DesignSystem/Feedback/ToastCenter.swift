import SwiftUI
import UIKit

/// A short message at the top of the screen, such as "¡Guardado!" or "¡Foto guardada!" (PDF §5 Screens 6 and 7).
struct Toast: Identifiable {
    /// Distinguishes toasts that have the same text.
    let id: Int
    /// The message's key in `Localizable.xcstrings`.
    let messageKey: String
    /// The optional small button, such as "Ver Mis fotos".
    let action: ToastAction?
}

/// The small button on a toast.
struct ToastAction {
    /// The button label's key in `Localizable.xcstrings`.
    let titleKey: String
    /// What the button does. The toast closes afterwards.
    let perform: @MainActor () -> Void

    /// Creates a toast button.
    /// - Parameters:
    ///   - titleKey: The label's key, such as `"toast.viewPhotos"`.
    ///   - perform: What the button does.
    init(titleKey: String, perform: @escaping @MainActor () -> Void) {
        self.titleKey = titleKey
        self.perform = perform
    }
}

/// Shows one toast at a time (PDF §5 Screen 7: "The toast disappears after 3 s").
///
/// The app root owns one, puts it in the environment and draws it with `.toastOverlay()`. Screens show toasts
/// through it:
///
/// ```swift
/// @Environment(ToastCenter.self) private var toasts: ToastCenter?
/// …
/// toasts?.show("toast.photoSaved", action: ToastAction(titleKey: "toast.viewPhotos") { router.openPhotos() })
/// ```
///
/// - A new toast replaces the current one and restarts the timer.
/// - VoiceOver announces the message. While VoiceOver is running, a toast with a button stays twice as long, so
///   there's time to reach the button.
/// - Tests inject `sleep`, so they don't wait real seconds.
@MainActor
@Observable
final class ToastCenter {
    /// The toast on screen, or `nil`.
    private(set) var current: Toast?

    /// The pending hide of ``current``. Exposed so tests can wait for it.
    @ObservationIgnored private(set) var hideTask: Task<Void, Never>?
    @ObservationIgnored private var nextID = 0
    @ObservationIgnored private let sleep: @MainActor (Duration) async throws -> Void
    @ObservationIgnored private let announce: @MainActor (String) -> Void
    @ObservationIgnored private let isVoiceOverRunning: @MainActor () -> Bool

    /// Creates a toast center.
    /// - Parameters:
    ///   - sleep: Waits for a duration; throws when cancelled. Tests pass a manual clock.
    ///   - announce: Speaks a message with VoiceOver.
    ///   - isVoiceOverRunning: Whether VoiceOver is on.
    init(
        sleep: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        announce: @escaping @MainActor (String) -> Void = ToastCenter.postAnnouncement,
        isVoiceOverRunning: @escaping @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning }
    ) {
        self.sleep = sleep
        self.announce = announce
        self.isVoiceOverRunning = isVoiceOverRunning
    }

    /// Shows a toast, replacing any current one.
    /// - Parameters:
    ///   - messageKey: The message's key in `Localizable.xcstrings`, such as `"toast.saved"`.
    ///   - action: An optional small button.
    func show(_ messageKey: String, action: ToastAction? = nil) {
        nextID += 1
        let toast = Toast(id: nextID, messageKey: messageKey, action: action)
        current = toast
        announce(Bundle.main.localizedString(forKey: messageKey, value: nil, table: nil))

        let duration = action != nil && isVoiceOverRunning() ? Metrics.toastDuration * 2 : Metrics.toastDuration
        hideTask?.cancel()
        hideTask = Task { [weak self, sleep] in
            do {
                try await sleep(duration)
            } catch {
                return
            }
            guard let self, !Task.isCancelled, self.current?.id == toast.id else { return }
            self.current = nil
        }
    }

    /// Runs the current toast's button action and closes the toast.
    func performAction() {
        let action = current?.action
        dismiss()
        action?.perform()
    }

    /// Closes the current toast now.
    func dismiss() {
        hideTask?.cancel()
        hideTask = nil
        current = nil
    }

    /// Asks VoiceOver to speak a message.
    /// - Parameter message: The text, already localized.
    static func postAnnouncement(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
