import Foundation

@testable import AlebrijeCore

/// Helpers for building catalogs in tests.
enum CatalogFixture {
    static func sample() throws -> Catalog {
        try Catalog.decode(try Fixture.data("catalog.sample.json"))
    }

    static func sampleJSON() throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: try Fixture.data("catalog.sample.json"))
    }

    static func data(_ json: JSONValue) throws -> Data {
        try JSONEncoder().encode(json)
    }
}

extension JSONValue {
    /// Reads or writes an array element. Out-of-range reads give `nil`; writes to non-arrays do nothing.
    subscript(index: Int) -> JSONValue? {
        get {
            guard case .array(let items) = self, items.indices.contains(index) else { return nil }
            return items[index]
        }
        set {
            guard case .array(var items) = self, items.indices.contains(index), let newValue else { return }
            items[index] = newValue
            self = .array(items)
        }
    }

    /// Changes the catalog part with `id` in place.
    mutating func editPart(_ id: String, _ edit: (inout JSONValue) -> Void) {
        guard case .array(var parts)? = self["parts"],
            let index = parts.firstIndex(where: { $0["id"] == .string(id) })
        else { return }
        edit(&parts[index])
        self["parts"] = .array(parts)
    }

    /// Appends to an array field.
    mutating func append(_ value: JSONValue, to key: String) {
        guard case .array(var items)? = self[key] else { return }
        items.append(value)
        self[key] = .array(items)
    }

    static func point(_ x: Double, _ y: Double) -> JSONValue { .array([.number(x), .number(y)]) }
}
