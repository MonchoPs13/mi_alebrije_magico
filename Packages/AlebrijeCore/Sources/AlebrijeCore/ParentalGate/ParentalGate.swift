/// A parental-gate multiplication, e.g. "¿Cuánto es doce por siete?" (PDF §5 Screen 9).
///
/// The core holds only the numbers. The app writes them out in words with the es-MX spell-out number format
/// and the `gate.question` string, and shows a number pad: answers are never offered as tappable choices,
/// because a child could guess (PDF §10).
public struct GateQuestion: Hashable, Sendable {
    /// Range of the first number (PDF: 11–19).
    public static let lhsRange = 11...19
    /// Range of the second number (PDF: 3–9).
    public static let rhsRange = 3...9
    /// Most digits an answer can have (19 × 9 = 171), to limit the number pad.
    public static let maxAnswerDigits = 3

    /// First number, 11–19.
    public let lhs: Int
    /// Second number, 3–9.
    public let rhs: Int

    /// Creates a question. Out-of-range numbers are clamped into range.
    /// - Parameters:
    ///   - lhs: First number.
    ///   - rhs: Second number.
    public init(lhs: Int, rhs: Int) {
        self.lhs = min(max(lhs, Self.lhsRange.lowerBound), Self.lhsRange.upperBound)
        self.rhs = min(max(rhs, Self.rhsRange.lowerBound), Self.rhsRange.upperBound)
    }

    /// The correct answer.
    public var answer: Int {
        lhs * rhs
    }

    private static let pairCount = lhsRange.count * rhsRange.count

    private var index: Int {
        (lhs - Self.lhsRange.lowerBound) * Self.rhsRange.count + (rhs - Self.rhsRange.lowerBound)
    }

    private init(index: Int) {
        self.init(
            lhs: Self.lhsRange.lowerBound + index / Self.rhsRange.count,
            rhs: Self.rhsRange.lowerBound + index % Self.rhsRange.count
        )
    }

    /// A random question, different from `previous` when one is given.
    /// - Parameters:
    ///   - previous: The question just shown, to avoid repeating it.
    ///   - rng: The random source.
    /// - Returns: A new question.
    public static func random(excluding previous: GateQuestion? = nil, using rng: inout some RandomNumberGenerator)
        -> GateQuestion
    {
        guard let previous else {
            return GateQuestion(index: Int.random(in: 0..<pairCount, using: &rng))
        }
        var index = Int.random(in: 0..<(pairCount - 1), using: &rng)
        if index >= previous.index { index += 1 }
        return GateQuestion(index: index)
    }
}

/// The state of one parental gate: required before Control parental, sharing a photo and opening any link
/// outside the app (PDF §5 Screen 9, §10).
///
/// A wrong answer brings a new question; the third wrong answer closes the gate. The app's `ParentalGateView`
/// shows ``question`` and calls ``submit(_:using:)`` with what was typed.
public struct ParentalGate: Hashable, Sendable {
    /// Wrong answers allowed before the gate closes (PDF: "After 3 wrong answers the modal closes").
    public static let maxWrongAnswers = 3

    /// The question being shown.
    public private(set) var question: GateQuestion
    /// Wrong answers so far.
    public private(set) var wrongAnswers = 0
    /// Where the gate stands.
    public private(set) var status: Status = .asking

    /// Where a gate stands.
    public enum Status: Hashable, Sendable {
        /// Waiting for an answer.
        case asking
        /// Answered correctly: the protected action may go ahead.
        case passed
        /// Three wrong answers: close the modal without going ahead.
        case lockedOut
    }

    /// The result of one answer.
    public enum Outcome: Hashable, Sendable {
        /// Correct: go ahead.
        case passed
        /// Wrong, with attempts left: show this new question.
        case tryAgain(GateQuestion)
        /// Wrong for the third time: close the modal.
        case lockedOut
    }

    /// Opens a gate with a random question.
    /// - Parameter rng: The random source.
    public init(using rng: inout some RandomNumberGenerator) {
        question = .random(using: &rng)
    }

    /// Checks an answer.
    ///
    /// After the gate has passed or locked out, further answers change nothing and return the same outcome.
    /// - Parameters:
    ///   - answer: The number typed on the pad.
    ///   - rng: The random source for the next question.
    /// - Returns: What the gate should do next.
    public mutating func submit(_ answer: Int, using rng: inout some RandomNumberGenerator) -> Outcome {
        switch status {
        case .passed: return .passed
        case .lockedOut: return .lockedOut
        case .asking: break
        }
        if answer == question.answer {
            status = .passed
            return .passed
        }
        wrongAnswers += 1
        if wrongAnswers >= Self.maxWrongAnswers {
            status = .lockedOut
            return .lockedOut
        }
        question = .random(excluding: question, using: &rng)
        return .tryAgain(question)
    }
}
