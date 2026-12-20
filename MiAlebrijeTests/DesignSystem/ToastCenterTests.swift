import Foundation
import Testing

@testable import MiAlebrije

/// Toasts show one at a time for 3 s, are announced to VoiceOver, and their button closes them (PDF §5).
@Suite("Toast center")
@MainActor
struct ToastCenterTests {
    /// A clock the test moves by hand: each `sleep` waits until the test fires it.
    @MainActor
    final class ManualSleeper {
        private(set) var requested: [Duration] = []
        private var waiting: [CheckedContinuation<Void, any Error>] = []

        func sleep(_ duration: Duration) async throws {
            requested.append(duration)
            try await withCheckedThrowingContinuation { waiting.append($0) }
        }

        /// Waits until `count` sleeps have started. The toast center's timer runs in a `Task`, which starts
        /// after `show` returns.
        func waitForSleeps(_ count: Int) async {
            for _ in 0..<1000 where requested.count < count {
                await Task.yield()
            }
            #expect(requested.count >= count, "The toast center never started its timer")
        }

        /// Ends the oldest pending sleep.
        func fireOldest() {
            guard !waiting.isEmpty else { return }
            waiting.removeFirst().resume()
        }

        /// Ends every pending sleep.
        func fireAll() {
            let pending = waiting
            waiting = []
            for continuation in pending {
                continuation.resume()
            }
        }
    }

    @MainActor
    final class Harness {
        let sleeper = ManualSleeper()
        var announcements: [String] = []
        var voiceOver = false
        var actionsRun = 0
        lazy var center = ToastCenter(
            sleep: { [sleeper] in try await sleeper.sleep($0) },
            announce: { [unowned self] in self.announcements.append($0) },
            isVoiceOverRunning: { [unowned self] in self.voiceOver }
        )

        /// A "Ver Mis fotos" button that counts its taps.
        var viewPhotos: ToastAction {
            ToastAction(titleKey: "toast.viewPhotos") { [unowned self] in self.actionsRun += 1 }
        }
    }

    @Test("A toast shows its message and is announced in Spanish")
    func showsAndAnnounces() async {
        let harness = Harness()
        harness.center.show("toast.saved")
        #expect(harness.center.current?.messageKey == "toast.saved")
        #expect(harness.announcements == ["¡Guardado!"])
        await harness.sleeper.waitForSleeps(1)
        harness.sleeper.fireAll()
    }

    @Test("It hides after 3 s")
    func hidesAfterThreeSeconds() async {
        let harness = Harness()
        harness.center.show("toast.saved")
        await harness.sleeper.waitForSleeps(1)
        #expect(harness.sleeper.requested == [.seconds(3)])
        #expect(harness.center.current != nil)
        harness.sleeper.fireAll()
        await harness.center.hideTask?.value
        #expect(harness.center.current == nil)
    }

    @Test("A new toast replaces the old one, and the old timer doesn't hide it")
    func newToastReplacesOld() async {
        let harness = Harness()
        harness.center.show("toast.saved")
        await harness.sleeper.waitForSleeps(1)
        let firstTimer = harness.center.hideTask
        harness.center.show("toast.photoSaved")
        await harness.sleeper.waitForSleeps(2)
        #expect(harness.center.current?.messageKey == "toast.photoSaved")
        #expect(harness.announcements == ["¡Guardado!", "¡Foto guardada!"])

        harness.sleeper.fireOldest()
        await firstTimer?.value
        #expect(harness.center.current?.messageKey == "toast.photoSaved")

        harness.sleeper.fireAll()
        await harness.center.hideTask?.value
        #expect(harness.center.current == nil)
    }

    @Test("The button runs its action and closes the toast")
    func actionClosesToast() async {
        let harness = Harness()
        harness.center.show("toast.photoSaved", action: harness.viewPhotos)
        #expect(harness.center.current?.action?.titleKey == "toast.viewPhotos")
        await harness.sleeper.waitForSleeps(1)
        harness.center.performAction()
        #expect(harness.actionsRun == 1)
        #expect(harness.center.current == nil)
        harness.sleeper.fireAll()
    }

    @Test("With VoiceOver on, a toast with a button stays 6 s; without a button, 3 s")
    func voiceOverGetsMoreTime() async {
        let harness = Harness()
        harness.voiceOver = true
        harness.center.show("toast.photoSaved", action: harness.viewPhotos)
        await harness.sleeper.waitForSleeps(1)
        harness.center.show("toast.saved")
        await harness.sleeper.waitForSleeps(2)
        #expect(harness.sleeper.requested == [.seconds(6), .seconds(3)])
        harness.sleeper.fireAll()
    }

    @Test("dismiss() closes the toast at once")
    func dismissCloses() async {
        let harness = Harness()
        harness.center.show("toast.saved")
        await harness.sleeper.waitForSleeps(1)
        harness.center.dismiss()
        #expect(harness.center.current == nil)
        #expect(harness.center.hideTask == nil)
        harness.sleeper.fireAll()
    }
}
