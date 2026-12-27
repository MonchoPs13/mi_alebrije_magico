/// Where Screen 4's options carousel can scroll, and what its arrows do (PDF §5 Screen 4, SPEC-builder §2.3).
///
/// The carousel shows `visibleCount` options at a time (3 on iPhone, 5 on iPad). Its position is the index of
/// the first visible option, the **start**. An arrow moves one page, and the start never goes past the point
/// where the last option is at the right edge, so the tray is never half empty. A swipe can leave the start
/// anywhere in between; the arrows work from wherever it is.
///
/// ```swift
/// let paging = CarouselPaging(visibleCount: 3, optionCount: 7)
/// paging.start(showing: 6)  // 4: options 4, 5 and 6 fill the tray
/// paging.next(from: 0)      // 3
/// ```
public struct CarouselPaging: Hashable, Sendable {
    /// How many options fit in the tray. At least 1.
    public let visibleCount: Int
    /// How many options there are. At least 0.
    public let optionCount: Int

    /// Creates the paging for a tray.
    /// - Parameters:
    ///   - visibleCount: How many options fit at once; values below 1 count as 1.
    ///   - optionCount: How many options there are; negative values count as 0.
    public init(visibleCount: Int, optionCount: Int) {
        self.visibleCount = max(1, visibleCount)
        self.optionCount = max(0, optionCount)
    }

    /// The largest start: the last option sits at the right edge. 0 when everything fits.
    public var lastStart: Int {
        max(0, optionCount - visibleCount)
    }

    /// The start that shows an option, used when a category opens: the page the option is on, pulled back so
    /// the tray stays full.
    /// - Parameter index: The option, usually the selected part. Out-of-range values are clamped.
    /// - Returns: The start to scroll to.
    public func start(showing index: Int) -> Int {
        guard optionCount > 0 else { return 0 }
        let clamped = min(max(0, index), optionCount - 1)
        return min(lastStart, clamped / visibleCount * visibleCount)
    }

    /// Where the left arrow goes: one page back, but not before the first option.
    /// - Parameter start: The current start.
    /// - Returns: The new start.
    public func previous(from start: Int) -> Int {
        max(0, clampedStart(start) - visibleCount)
    }

    /// Where the right arrow goes: one page on, but not past ``lastStart``.
    /// - Parameter start: The current start.
    /// - Returns: The new start.
    public func next(from start: Int) -> Int {
        min(lastStart, clampedStart(start) + visibleCount)
    }

    /// Whether the left arrow does anything; when it doesn't, it's dimmed.
    /// - Parameter start: The current start.
    /// - Returns: `true` when there are options to the left.
    public func canGoBack(from start: Int) -> Bool {
        clampedStart(start) > 0
    }

    /// Whether the right arrow does anything; when it doesn't, it's dimmed.
    /// - Parameter start: The current start.
    /// - Returns: `true` when there are options to the right.
    public func canGoForward(from start: Int) -> Bool {
        clampedStart(start) < lastStart
    }

    /// Whether an option is in the tray.
    /// - Parameters:
    ///   - index: The option.
    ///   - start: The current start.
    /// - Returns: `true` when the option is one of the visible ones.
    public func isVisible(_ index: Int, from start: Int) -> Bool {
        let first = clampedStart(start)
        return index >= first && index < min(optionCount, first + visibleCount)
    }

    private func clampedStart(_ start: Int) -> Int {
        min(max(0, start), lastStart)
    }
}
