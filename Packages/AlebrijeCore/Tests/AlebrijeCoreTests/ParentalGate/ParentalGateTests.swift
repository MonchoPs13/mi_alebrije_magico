import Testing

@testable import AlebrijeCore

@Suite("Parental gate")
struct ParentalGateTests {
    @Test("Questions always use 11–19 times 3–9, and cover every pair")
    func ranges() {
        var rng = SeededGenerator(seed: 2026)
        var seen = Set<GateQuestion>()
        for _ in 0..<1000 {
            let question = GateQuestion.random(using: &rng)
            #expect(GateQuestion.lhsRange.contains(question.lhs))
            #expect(GateQuestion.rhsRange.contains(question.rhs))
            seen.insert(question)
        }
        #expect(seen.count == 63)
    }

    @Test("A new question is never the same as the previous one")
    func noRepeat() {
        var rng = SeededGenerator(seed: 5)
        var previous = GateQuestion.random(using: &rng)
        for _ in 0..<1000 {
            let next = GateQuestion.random(excluding: previous, using: &rng)
            #expect(next != previous)
            #expect(GateQuestion.lhsRange.contains(next.lhs) && GateQuestion.rhsRange.contains(next.rhs))
            previous = next
        }
    }

    @Test("Answers have at most 3 digits")
    func answerDigits() {
        #expect(GateQuestion(lhs: 19, rhs: 9).answer == 171)
        #expect(String(GateQuestion(lhs: 19, rhs: 9).answer).count == GateQuestion.maxAnswerDigits)
        #expect(GateQuestion(lhs: 12, rhs: 7).answer == 84)
    }

    @Test("Out-of-range numbers are clamped")
    func clamped() {
        #expect(GateQuestion(lhs: 2, rhs: 20) == GateQuestion(lhs: 11, rhs: 9))
    }

    @Test("The right answer passes")
    func pass() {
        var rng = SeededGenerator(seed: 1)
        var gate = ParentalGate(using: &rng)
        #expect(gate.submit(gate.question.answer, using: &rng) == .passed)
        #expect(gate.status == .passed)
    }

    @Test("A wrong answer brings a different question; the third wrong answer locks out")
    func wrongAnswers() {
        var rng = SeededGenerator(seed: 1)
        var gate = ParentalGate(using: &rng)
        let first = gate.question
        let outcome = gate.submit(first.answer + 1, using: &rng)
        guard case .tryAgain(let second) = outcome else {
            Issue.record("expected tryAgain, got \(outcome)")
            return
        }
        #expect(second != first)
        #expect(gate.question == second)
        #expect(gate.wrongAnswers == 1)

        if case .tryAgain = gate.submit(0, using: &rng) {
        } else {
            Issue.record("second wrong answer should allow another try")
        }
        #expect(gate.submit(0, using: &rng) == .lockedOut)
        #expect(gate.status == .lockedOut)
    }

    @Test("A correct answer after two wrong ones still passes")
    func passAfterMistakes() {
        var rng = SeededGenerator(seed: 8)
        var gate = ParentalGate(using: &rng)
        _ = gate.submit(0, using: &rng)
        _ = gate.submit(0, using: &rng)
        #expect(gate.submit(gate.question.answer, using: &rng) == .passed)
    }

    @Test("Once finished, the gate keeps its outcome")
    func finishedGateIsFinal() {
        var rng = SeededGenerator(seed: 3)
        var locked = ParentalGate(using: &rng)
        for _ in 0..<3 { _ = locked.submit(0, using: &rng) }
        #expect(locked.submit(locked.question.answer, using: &rng) == .lockedOut, "no second chance after lock-out")

        var passed = ParentalGate(using: &rng)
        _ = passed.submit(passed.question.answer, using: &rng)
        #expect(passed.submit(0, using: &rng) == .passed)
    }
}
