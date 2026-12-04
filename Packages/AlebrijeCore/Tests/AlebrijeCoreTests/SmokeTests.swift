import Testing

@testable import AlebrijeCore

@Suite("Package smoke test")
struct SmokeTests {
    @Test("The package builds and exposes its contract version")
    func contractVersionIsSet() {
        #expect(AlebrijeCore.contractVersion >= 1)
    }
}
