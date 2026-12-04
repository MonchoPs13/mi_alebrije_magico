/// A bounded history of previous states for Deshacer (PDF §5 Screen 5: "up to 30 steps").
///
/// Stores whole snapshots, so undo restores the exact previous state for every kind of action. When full,
/// pushing drops the oldest snapshot.
public struct UndoStack<State: Hashable & Sendable>: Hashable, Sendable {
    /// Most snapshots kept.
    public let capacity: Int
    private var snapshots: [State] = []

    /// Creates an empty history.
    /// - Parameter capacity: Most snapshots kept; at least 1.
    public init(capacity: Int = 30) {
        self.capacity = max(1, capacity)
    }

    /// Whether there is anything to undo.
    public var canUndo: Bool {
        !snapshots.isEmpty
    }

    /// How many steps can be undone.
    public var count: Int {
        snapshots.count
    }

    /// Records the state from before an action.
    /// - Parameter state: The state to return to on undo.
    public mutating func push(_ state: State) {
        snapshots.append(state)
        if snapshots.count > capacity {
            snapshots.removeFirst(snapshots.count - capacity)
        }
    }

    /// Takes the most recent snapshot off the history.
    /// - Returns: The state to restore, or `nil` if there's nothing to undo.
    public mutating func undo() -> State? {
        snapshots.popLast()
    }

    /// Forgets the whole history.
    public mutating func removeAll() {
        snapshots.removeAll()
    }
}
