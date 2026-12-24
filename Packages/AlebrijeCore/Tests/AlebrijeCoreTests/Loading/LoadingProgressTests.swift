import Foundation
import Testing

@testable import AlebrijeCore

@Suite("Loading progress (PDF §5 Screen 1)")
struct LoadingProgressTests {
    @Test("The steps' shares add up to the whole bar")
    func weightsAddUp() {
        let total = LoadingStep.allCases.reduce(0) { $0 + $1.weight }
        #expect(abs(total - 1) < 1e-9)
        #expect(LoadingStep.allCases.allSatisfy { $0.weight > 0 })
    }

    @Test("It starts empty and ends at exactly 1.0, in any order")
    func startsEmptyEndsFull() {
        #expect(LoadingProgress().fraction == 0)
        for order in [LoadingStep.allCases, LoadingStep.allCases.reversed()] {
            var progress = LoadingProgress()
            for step in order {
                progress.complete(step)
            }
            #expect(progress.isComplete)
            #expect(progress.fraction == 1)
        }
    }

    @Test("The bar never goes backwards, even when a step is reported twice")
    func neverBackwards() {
        var progress = LoadingProgress()
        var last = progress.fraction
        for step in [LoadingStep.loadCatalog, .openStore, .loadCatalog, .preloadThumbnails, .openStore] {
            progress.complete(step)
            #expect(progress.fraction >= last)
            last = progress.fraction
        }
        #expect(abs(progress.fraction - 0.8) < 1e-9)
        #expect(!progress.isComplete)
    }

    @Test("It leaves only with every step done and the fact shown for 3 s")
    func leaving() {
        var progress = LoadingProgress()
        #expect(!progress.canLeave(factShownFor: .seconds(10)), "Steps are left")
        for step in LoadingStep.allCases {
            progress.complete(step)
        }
        #expect(!progress.canLeave(factShownFor: .milliseconds(2999)), "The fact needs 3 s")
        #expect(progress.canLeave(factShownFor: .seconds(3)))
        #expect(progress.canLeave(factShownFor: .seconds(8)))
    }
}
