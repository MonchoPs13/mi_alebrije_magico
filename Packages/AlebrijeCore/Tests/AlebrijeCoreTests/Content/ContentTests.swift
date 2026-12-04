import Foundation
import Testing

@testable import AlebrijeCore

@Suite("SeededGenerator")
struct SeededGeneratorTests {
    @Test("The same seed gives the same sequence")
    func deterministic() {
        var first = SeededGenerator(seed: 42)
        var second = SeededGenerator(seed: 42)
        let a = (0..<20).map { _ in first.next() }
        let b = (0..<20).map { _ in second.next() }
        #expect(a == b)
    }

    @Test("Different seeds give different sequences")
    func seedsDiffer() {
        var first = SeededGenerator(seed: 1)
        var second = SeededGenerator(seed: 2)
        #expect((0..<5).map { _ in first.next() } != (0..<5).map { _ in second.next() })
    }

    @Test("Known first value for seed 0 (pins the algorithm across platforms)")
    func knownValue() {
        var generator = SeededGenerator(seed: 0)
        #expect(generator.next() == 0xE220_A839_7B1D_CDAF)
    }
}

@Suite("NonRepeatingPicker (facts and names)")
struct NonRepeatingPickerTests {
    static let facts = (1...20).map { String(format: "fact.%02d", $0) }

    @Test("Never returns the same item twice in a row over 1,000 draws")
    func noImmediateRepeats() throws {
        var picker = try #require(FactProvider(Self.facts))
        var rng = SeededGenerator(seed: 7)
        var previous: String?
        for _ in 0..<1000 {
            let fact = picker.next(using: &rng)
            #expect(fact != previous)
            previous = fact
        }
    }

    @Test("Eventually returns every item")
    func coversAll() throws {
        var picker = try #require(RandomNameProvider(["Chimali", "Sol", "Luna", "Koko"]))
        var rng = SeededGenerator(seed: 3)
        let drawn = Set((0..<200).map { _ in picker.next(using: &rng) })
        #expect(drawn == ["Chimali", "Sol", "Luna", "Koko"])
    }

    @Test("Two items alternate")
    func twoItemsAlternate() throws {
        var picker = try #require(RandomNameProvider(["Sol", "Luna"]))
        var rng = SeededGenerator(seed: 9)
        let first = picker.next(using: &rng)
        let second = picker.next(using: &rng)
        let third = picker.next(using: &rng)
        #expect(first != second)
        #expect(third == first)
    }

    @Test("The same seed gives the same picks")
    func repeatable() throws {
        var a = try #require(FactProvider(Self.facts))
        var b = try #require(FactProvider(Self.facts))
        var rngA = SeededGenerator(seed: 11)
        var rngB = SeededGenerator(seed: 11)
        #expect((0..<50).map { _ in a.next(using: &rngA) } == (0..<50).map { _ in b.next(using: &rngB) })
    }

    @Test("A single item is returned every time, without looping forever")
    func singleItem() throws {
        var picker = try #require(RandomNameProvider(["Chispa"]))
        var rng = SeededGenerator(seed: 0)
        #expect((0..<3).map { _ in picker.next(using: &rng) } == ["Chispa", "Chispa", "Chispa"])
        #expect(picker.last == "Chispa")
    }

    @Test("Duplicates are removed, so a repeat can't sneak in")
    func duplicatesRemoved() throws {
        var picker = try #require(RandomNameProvider(["Sol", "Sol", "Luna"]))
        #expect(picker.items == ["Sol", "Luna"])
        var rng = SeededGenerator(seed: 5)
        let picks = (0..<10).map { _ in picker.next(using: &rng) }
        #expect(zip(picks, picks.dropFirst()).allSatisfy { $0 != $1 })
    }

    @Test("An empty list can't make a picker")
    func emptyList() {
        #expect(FactProvider([]) == nil)
    }
}
