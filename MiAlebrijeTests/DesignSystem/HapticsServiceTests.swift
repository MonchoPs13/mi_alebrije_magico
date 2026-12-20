import Testing

@testable import MiAlebrije

/// Haptics follow PDF §3: ".light for taps, .medium for selecting a part, .success notification for saves".
@Suite("Haptics service")
@MainActor
struct HapticsServiceTests {
    @Test("Each event maps to the PDF's haptic")
    func mapping() {
        #expect(HapticsService.output(for: .tap) == .impact(.light))
        #expect(HapticsService.output(for: .select) == .impact(.medium))
        #expect(HapticsService.output(for: .success) == .notification(.success))
    }

    @Test("Playing every event doesn't crash, with or without haptic hardware")
    func playsEveryEvent() {
        let service = HapticsService()
        for event in HapticEvent.allCases {
            service.play(event)
        }
    }

    @Test("The recording fake used by previews records every event")
    func recordingFake() {
        let fake = RecordingHapticPlayer()
        fake.play(.tap)
        fake.play(.success)
        #expect(fake.events == [.tap, .success])
    }
}
