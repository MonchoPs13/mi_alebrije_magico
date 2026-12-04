/// Picks random items from a list, never returning the same item twice in a row.
///
/// Used for "¿Sabías que…?" facts and for the random-name dice (PDF §5 Screens 1, 3 and 6, §9), where an
/// immediate repeat looks like the button didn't work. Duplicates in the list are removed, keeping the first.
/// A list with one item returns that item every time.
public struct NonRepeatingPicker<Item: Hashable & Sendable>: Sendable {
    /// The distinct items, in their original order.
    public let items: [Item]
    private var lastIndex: Int?

    /// Creates a picker, or returns `nil` when there is nothing to pick from.
    /// - Parameter items: The candidates. Duplicates are removed.
    public init?(_ items: [Item]) {
        var seen = Set<Item>()
        let unique = items.filter { seen.insert($0).inserted }
        guard !unique.isEmpty else { return nil }
        self.items = unique
    }

    /// The most recently returned item, if any.
    public var last: Item? {
        lastIndex.map { items[$0] }
    }

    /// Returns a random item that differs from the previous one whenever the list has more than one item.
    /// - Parameter rng: The random source.
    /// - Returns: The chosen item.
    public mutating func next(using rng: inout some RandomNumberGenerator) -> Item {
        guard items.count > 1 else {
            lastIndex = 0
            return items[0]
        }
        guard let previous = lastIndex else {
            let index = Int.random(in: 0..<items.count, using: &rng)
            lastIndex = index
            return items[index]
        }
        // Draw from the other count - 1 items, then skip over the previous one.
        var index = Int.random(in: 0..<(items.count - 1), using: &rng)
        if index >= previous { index += 1 }
        lastIndex = index
        return items[index]
    }
}

/// Picks "¿Sabías que…?" fact keys (PDF §9). Values are String Catalog keys such as `"fact.01"`.
public typealias FactProvider = NonRepeatingPicker<String>

/// Picks names for the dice button on Screen 6 (PDF §9 "Random names"). Names are shown as-is, not localized.
public typealias RandomNameProvider = NonRepeatingPicker<String>
