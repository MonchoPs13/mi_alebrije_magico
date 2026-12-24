import Foundation

/// One piece of real work the loading screen waits for (PDF §5 Screen 1: "The bar shows real work").
///
/// Each step has a fixed share of the bar, so the bar moves the same way on every launch whatever order the
/// steps finish in. The shares add up to 1.
public enum LoadingStep: String, CaseIterable, Hashable, Sendable {
    /// Open the SwiftData store.
    case openStore
    /// Load and check `catalog.json`.
    case loadCatalog
    /// Delete image files no saved row owns (PDF §12).
    case cleanUpFiles
    /// Get the sound effects ready.
    case prepareAudio
    /// Decode the thumbnails of the most recently used profile, so its gallery opens without blanks.
    case preloadThumbnails

    /// This step's share of the bar, from 0 to 1.
    public var weight: Double {
        switch self {
        case .openStore: 0.3
        case .loadCatalog: 0.2
        case .cleanUpFiles: 0.1
        case .prepareAudio: 0.1
        case .preloadThumbnails: 0.3
        }
    }
}

/// How far the loading screen has got, and whether it may leave (PDF §5 Screen 1).
///
/// ```swift
/// var progress = LoadingProgress()
/// progress.complete(.openStore)        // fraction 0.3
/// progress.canLeave(factShownFor: .seconds(1))   // false: steps left, and too soon
/// ```
///
/// Completing steps only ever adds to the bar, so it never goes backwards, and it reads exactly 1.0 once every
/// step is done.
public struct LoadingProgress: Hashable, Sendable {
    /// How long the fact must be on screen before the app moves on, so it can be read (PDF §5 Screen 1).
    public static let minimumFactTime: Duration = .seconds(3)

    /// The steps done so far.
    public private(set) var completed: Set<LoadingStep> = []

    /// Starts with nothing done.
    public init() {}

    /// The bar's position, from 0 to 1.
    public var fraction: Double {
        if isComplete { return 1 }
        return min(1, completed.reduce(0) { $0 + $1.weight })
    }

    /// Whether every step is done.
    public var isComplete: Bool {
        completed.count == LoadingStep.allCases.count
    }

    /// Marks a step done. Completing it again changes nothing.
    /// - Parameter step: The finished step.
    public mutating func complete(_ step: LoadingStep) {
        completed.insert(step)
    }

    /// Whether the loading screen may move on: every step done and the fact read for long enough. There's no
    /// skip button (PDF §5 Screen 1).
    /// - Parameter factShownFor: How long the fact has been on screen.
    /// - Returns: `true` when both conditions hold.
    public func canLeave(factShownFor: Duration) -> Bool {
        isComplete && factShownFor >= Self.minimumFactTime
    }
}
