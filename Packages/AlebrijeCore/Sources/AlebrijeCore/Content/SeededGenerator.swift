/// A small, fast, deterministic random number generator (SplitMix64).
///
/// The core never calls the system random source directly: every function that needs randomness takes an
/// `inout some RandomNumberGenerator`. The app passes `SystemRandomNumberGenerator`; tests pass a
/// `SeededGenerator` so results are repeatable. Not for anything security-related.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    /// Creates a generator. The same seed always produces the same sequence.
    /// - Parameter seed: Any value; `0` is fine.
    public init(seed: UInt64) {
        state = seed
    }

    /// Returns the next 64 random bits.
    /// - Returns: A pseudo-random value.
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
