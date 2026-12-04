/// One problem found in `catalog.json`.
///
/// Errors make the catalog unusable: ``Catalog/decode(_:)`` refuses it. Warnings are allowed, for example
/// fewer items than the PDF §9 content list while placeholder art is in use. `catalog-lint` prints both.
public struct CatalogIssue: Hashable, Sendable, CustomStringConvertible {
    /// How serious an issue is.
    public enum Severity: String, Hashable, Sendable {
        /// The catalog can't be used until this is fixed.
        case error
        /// Worth fixing before release, but the app works.
        case warning
    }

    /// How serious the issue is.
    public let severity: Severity
    /// Where the issue is, e.g. `"parts[body_jaguar].variants.sitting.anchors.head"`.
    public let path: String
    /// What is wrong, in plain words.
    public let message: String

    /// Creates an issue.
    /// - Parameters:
    ///   - severity: How serious it is.
    ///   - path: Where it is.
    ///   - message: What is wrong.
    public init(_ severity: Severity, at path: String, _ message: String) {
        self.severity = severity
        self.path = path
        self.message = message
    }

    /// `"error: <path>: <message>"`, the format `catalog-lint` prints.
    public var description: String {
        "\(severity.rawValue): \(path): \(message)"
    }
}

/// Why a catalog couldn't be loaded.
public enum CatalogError: Error, Hashable, Sendable {
    /// The JSON doesn't have the expected shape: a key is missing or a value has the wrong type.
    case malformed(path: String, reason: String)
    /// The JSON has the right shape but breaks catalog rules. Holds every error-level issue.
    case invalid([CatalogIssue])
}
