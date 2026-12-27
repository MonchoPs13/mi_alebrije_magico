import Foundation
import Testing

@testable import AlebrijeCore

enum EditFixtures {
    static let belly = RegionKey(part: .body, region: "belly")
    static let headBase = RegionKey(part: .head, region: "base")
    static let wingsBase = RegionKey(part: .wings, region: "base")
    static let stickerID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

    /// A decorated design: paint on body, head and wings, a pattern, a shine, and stickers on body and wings.
    static let decorated = AlebrijeConfig(
        headID: "head_jaguar",
        bodyID: "body_felino",
        wingsID: "wings_monarca",
        tailID: "tail_dragon",
        regions: [
            belly: RegionStyle(colorID: "color_amarillo", patternID: "pattern_puntos", patternColorID: "color_morado"),
            headBase: RegionStyle(colorID: "color_turquesa", shineID: "gold"),
            wingsBase: RegionStyle(colorID: "color_rosa_mexicano"),
        ],
        stickers: [
            Sticker(id: stickerID, stickerID: "sticker_cempasuchil", part: .body, position: .center),
            Sticker(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
                stickerID: "sticker_calaverita",
                part: .wings,
                position: NormalizedPoint(x: 0.3, y: 0.4)
            ),
        ]
    )
}

@Suite("Config edits")
struct ConfigEditTests {
    typealias F = EditFixtures

    @Test("A new alebrije starts with the default parts and no decoration")
    func defaultConfig() throws {
        let config = AlebrijeConfig.default(from: try CatalogFixture.sample())
        #expect(
            config
                == AlebrijeConfig(
                    headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon"))
        #expect(!config.isDecorated)
    }

    @Test("Swapping a part resets only that part's decoration and stickers")
    func replacePartResetsThatSlot() {
        var config = F.decorated
        config.replacePart(.body, with: "body_ave")
        #expect(config.bodyID == "body_ave")
        #expect(config.regions[F.belly] == nil)
        #expect(config.regions[F.headBase] != nil)
        #expect(config.regions[F.wingsBase] != nil)
        #expect(config.stickers.map(\.part) == [.wings])
    }

    @Test("Picking the part that's already there keeps all decoration")
    func samePartIsNoOp() {
        var config = F.decorated
        config.replacePart(.body, with: "body_felino")
        #expect(config == F.decorated)
    }

    @Test("\"Sin alas\" removes the wings and their decoration")
    func noWings() {
        var config = F.decorated
        config.replacePart(.wings, with: nil)
        #expect(!config.hasWings)
        #expect(config.regions[F.wingsBase] == nil)
        #expect(!config.stickers.contains { $0.part == .wings })
    }

    @Test("Only wings can be empty; nil for another slot does nothing")
    func nilForOtherSlots() {
        var config = F.decorated
        for slot in [PartSlot.head, .body, .tail] {
            config.replacePart(slot, with: nil)
        }
        #expect(config == F.decorated)
    }

    @Test("Replacing all parts follows the per-slot rules")
    func replaceParts() {
        var config = F.decorated
        config.replaceParts(
            with: PartSelection(headID: "head_jaguar", bodyID: "body_ave", wingsID: nil, tailID: "tail_dragon"))
        #expect(config.headID == "head_jaguar")
        #expect(config.regions[F.headBase] != nil, "the head didn't change, so its paint stays")
        #expect(config.bodyID == "body_ave")
        #expect(config.wingsID == nil)
        #expect(config.stickers.isEmpty)
    }

    @Test("Filling sets the color and keeps the pattern")
    func fill() {
        var config = F.decorated
        config.fill(F.belly, colorID: "color_rosa_mexicano")
        #expect(
            config.regions[F.belly]
                == RegionStyle(
                    colorID: "color_rosa_mexicano", patternID: "pattern_puntos", patternColorID: "color_morado"))
        config.fill(RegionKey(part: .tail, region: "tip"), colorID: "color_amarillo")
        #expect(config.regions[RegionKey(part: .tail, region: "tip")] == RegionStyle(colorID: "color_amarillo"))
    }

    @Test("A pattern takes the given color; \"Sin patrón\" removes both")
    func pattern() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        config.applyPattern(F.belly, patternID: "pattern_rayas", colorID: "color_morado")
        #expect(config.regions[F.belly] == RegionStyle(patternID: "pattern_rayas", patternColorID: "color_morado"))
        config.applyPattern(F.belly, patternID: nil, colorID: "color_morado")
        #expect(config.regions[F.belly] == nil, "an empty style is removed")
    }

    @Test("Shine toggles on and off, and switching replaces it")
    func shine() {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        config.toggleShine(F.belly, shineID: "gold")
        #expect(config.regions[F.belly]?.shineID == "gold")
        config.toggleShine(F.belly, shineID: "stars")
        #expect(config.regions[F.belly]?.shineID == "stars")
        config.toggleShine(F.belly, shineID: "stars")
        #expect(config.regions[F.belly] == nil)
    }

    @Test("The 31st sticker is refused and nothing changes")
    func stickerLimit() throws {
        var config = AlebrijeConfig(headID: "h", bodyID: "b", wingsID: nil, tailID: "t")
        for _ in 0..<30 {
            try config.addSticker(Sticker(stickerID: "s", part: .body, position: .center))
        }
        let full = config
        #expect(throws: EditError.stickerLimitReached) {
            try config.addSticker(Sticker(stickerID: "s", part: .body, position: .center))
        }
        #expect(config == full)
    }

    @Test("Updating a sticker replaces it by ID; an unknown ID does nothing")
    func updateSticker() {
        var config = F.decorated
        var moved = config.stickers[0]
        moved.position = NormalizedPoint(x: 0.1, y: 0.2)
        moved.scale = 5
        moved.rotation = 1
        config.updateSticker(moved)
        #expect(config.stickers[0].position == NormalizedPoint(x: 0.1, y: 0.2))
        #expect(config.stickers[0].scale == 2, "scale stays within 0.5…2")
        let before = config
        config.updateSticker(Sticker(stickerID: "s", part: .body, position: .center))
        #expect(config == before)
    }

    @Test("Removing a sticker and clearing decoration")
    func removeAndClear() {
        var config = F.decorated
        config.removeSticker(id: F.stickerID)
        #expect(config.stickers.count == 1)
        config.clearDecoration()
        #expect(!config.isDecorated)
        #expect(config.bodyID == "body_felino" && config.wingsID == "wings_monarca", "parts are kept")
    }

    @Test("Sorpresa picks real parts, is repeatable with a seed, and can choose \"Sin alas\"")
    func surprise() throws {
        let catalog = try CatalogFixture.sample()
        var a = SeededGenerator(seed: 99)
        var b = SeededGenerator(seed: 99)
        #expect(PartSelection.random(from: catalog, using: &a) == PartSelection.random(from: catalog, using: &b))

        var rng = SeededGenerator(seed: 1)
        let picks = (0..<200).map { _ in PartSelection.random(from: catalog, using: &rng) }
        #expect(picks.allSatisfy { catalog.part($0.headID)?.slot == .head && catalog.part($0.bodyID)?.slot == .body })
        #expect(Set(picks.map(\.bodyID)) == ["body_felino", "body_ave"])
        #expect(Set(picks.map(\.wingsID)) == ["wings_monarca", nil])
    }

    @Test("Sorpresa always changes something when the catalog allows it")
    func surpriseChanges() throws {
        let catalog = try CatalogFixture.sample()
        var rng = SeededGenerator(seed: 7)
        for _ in 0..<200 {
            let current = PartSelection.random(from: catalog, using: &rng)
            let pick = PartSelection.surprise(from: catalog, current: current, using: &rng)
            #expect(pick != current)
            #expect(catalog.part(pick.headID)?.slot == .head)
            #expect(catalog.part(pick.tailID)?.slot == .tail)
        }
    }

    @Test("Sorpresa gives up after 10 draws instead of looping forever")
    func surpriseGivesUp() throws {
        let catalog = try CatalogFixture.sample()
        var rng = CountingZeroGenerator()
        let first = PartSelection.random(from: catalog, using: &rng)
        let drawsPerPick = rng.calls
        let pick = PartSelection.surprise(from: catalog, current: first, using: &rng)
        #expect(pick == first)
        #expect(rng.calls == drawsPerPick * (1 + PartSelection.surpriseAttempts))
    }

    @Test("A selection reads an alebrije's parts")
    func selectionFromConfig() {
        let selection = PartSelection(EditFixtures.decorated)
        #expect(
            selection
                == PartSelection(
                    headID: "head_jaguar", bodyID: "body_felino", wingsID: "wings_monarca", tailID: "tail_dragon")
        )
    }
}

/// Always returns 0, so every random pick is the first option; counts how often it's asked.
private struct CountingZeroGenerator: RandomNumberGenerator {
    var calls = 0

    mutating func next() -> UInt64 {
        calls += 1
        return 0
    }
}

@Suite("UndoStack")
struct UndoStackTests {
    @Test("Undo returns states newest first")
    func lifo() {
        var stack = UndoStack<Int>()
        stack.push(1)
        stack.push(2)
        #expect(stack.undo() == 2)
        #expect(stack.undo() == 1)
        #expect(stack.undo() == nil)
        #expect(!stack.canUndo)
    }

    @Test("When full, the oldest step is dropped")
    func capacity() {
        var stack = UndoStack<Int>(capacity: 30)
        for value in 0..<35 { stack.push(value) }
        #expect(stack.count == 30)
        let undone = (0..<30).compactMap { _ in stack.undo() }
        #expect(undone == Array((5..<35).reversed()))
        #expect(!stack.canUndo)
    }

    @Test("removeAll forgets everything; capacity is at least 1")
    func clearAndMinimum() {
        var stack = UndoStack<Int>(capacity: 0)
        #expect(stack.capacity == 1)
        stack.push(1)
        stack.push(2)
        #expect(stack.count == 1)
        stack.removeAll()
        #expect(!stack.canUndo)
    }
}

@Suite("DraftState")
struct DraftStateTests {
    typealias F = EditFixtures

    static let decorationChanges: [DraftChange] = [
        .fill(F.belly, colorID: "color_rosa_mexicano"),
        .fill(RegionKey(part: .tail, region: "tip"), colorID: "color_amarillo"),
        .pattern(F.belly, patternID: "pattern_rayas", colorID: "color_turquesa"),
        .pattern(F.belly, patternID: nil, colorID: nil),
        .shine(F.headBase, shineID: "gold"),
        .shine(F.belly, shineID: "rainbow"),
        .addSticker(Sticker(stickerID: "sticker_calaverita", part: .head, position: .center)),
        .updateSticker(
            Sticker(
                id: F.stickerID, stickerID: "sticker_cempasuchil", part: .body, position: .zero, scale: 1.5,
                rotation: 0.4)),
        .removeSticker(F.stickerID),
        .clearDecoration,
    ]

    @Test("Undo restores the exact previous design for every decoration action", arguments: decorationChanges)
    func undoRestoresExactly(change: DraftChange) throws {
        var draft = DraftState(new: F.decorated)
        try draft.apply(change)
        #expect(draft.config != F.decorated, "the action must change something for this test to mean anything")
        #expect(draft.canUndo)
        draft.undo()
        #expect(draft.config == F.decorated)
        #expect(!draft.canUndo)
    }

    @Test("A fresh new draft has nothing unsaved but still needs saving")
    func freshNewDraft() {
        let draft = DraftState(new: F.decorated)
        #expect(!draft.hasUnsavedChanges)
        #expect(draft.needsSave)
        #expect(draft.alebrijeID == nil)
        #expect(!draft.canUndo)
    }

    @Test("A fresh edit of a saved alebrije needs nothing")
    func freshEdit() {
        let id = UUID()
        let draft = DraftState(editing: id, config: F.decorated)
        #expect(!draft.hasUnsavedChanges)
        #expect(!draft.needsSave)
        #expect(draft.alebrijeID == id)
    }

    @Test("An action that changes nothing records nothing")
    func noOpChange() throws {
        var draft = DraftState(editing: UUID(), config: F.decorated)
        try draft.apply(.fill(F.belly, colorID: "color_amarillo"))
        try draft.apply(.replacePart(.body, "body_felino"))
        #expect(!draft.canUndo)
        #expect(!draft.hasUnsavedChanges)
    }

    @Test(
        "Swapping a part clears the undo history",
        arguments: [
            DraftChange.replacePart(.head, "head_xolo"),
            .replaceParts(PartSelection(headID: "head_xolo", bodyID: "body_ave", wingsID: nil, tailID: "tail_dragon")),
        ])
    func partChangeClearsHistory(change: DraftChange) throws {
        var draft = DraftState(editing: UUID(), config: F.decorated)
        try draft.apply(.fill(F.belly, colorID: "color_rosa_mexicano"))
        #expect(draft.canUndo)
        try draft.apply(change)
        #expect(!draft.canUndo)
        #expect(draft.hasUnsavedChanges)
    }

    @Test("Deshacer goes back at most 30 steps")
    func undoLimit() throws {
        var draft = DraftState(new: F.decorated)
        let colors = ["color_rosa_mexicano", "color_turquesa"]
        for step in 0..<35 {
            try draft.apply(.fill(F.belly, colorID: colors[step % 2]))
        }
        var undone = 0
        while draft.canUndo {
            draft.undo()
            undone += 1
        }
        #expect(undone == 30)
        #expect(draft.config != F.decorated, "the 5 oldest steps can't be undone")
    }

    @Test("A refused sticker leaves the draft and its history unchanged")
    func stickerLimitThroughDraft() throws {
        var config = F.decorated
        config.stickers = (0..<30).map { _ in Sticker(stickerID: "sticker_cempasuchil", part: .body, position: .center)
        }
        var draft = DraftState(new: config)
        #expect(throws: EditError.stickerLimitReached) {
            try draft.apply(.addSticker(Sticker(stickerID: "sticker_cempasuchil", part: .body, position: .center)))
        }
        #expect(draft.config == config)
        #expect(!draft.canUndo)
    }

    @Test("Saving marks the draft clean, and saving again keeps the same alebrije")
    func saving() throws {
        var draft = DraftState(new: F.decorated)
        try draft.apply(.fill(F.belly, colorID: "color_rosa_mexicano"))
        #expect(draft.hasUnsavedChanges)

        let id = UUID()
        draft.markSaved(alebrijeID: id)
        #expect(!draft.hasUnsavedChanges)
        #expect(!draft.needsSave)
        #expect(draft.alebrijeID == id)

        try draft.apply(.shine(F.belly, shineID: "stars"))
        #expect(draft.needsSave)
        draft.markSaved(alebrijeID: id)
        #expect(draft.alebrijeID == id)
        #expect(!draft.needsSave)
    }

    @Test("Undoing past a save brings back unsaved changes; undoing to the start of a new draft clears them")
    func undoAndSaveStatus() throws {
        var draft = DraftState(new: F.decorated)
        try draft.apply(.fill(F.belly, colorID: "color_rosa_mexicano"))
        draft.undo()
        #expect(!draft.hasUnsavedChanges, "back to the starting design")
        #expect(draft.needsSave, "but a new alebrije still has to be saved once")

        try draft.apply(.fill(F.belly, colorID: "color_rosa_mexicano"))
        draft.markSaved(alebrijeID: UUID())
        draft.undo()
        #expect(draft.hasUnsavedChanges, "the saved design had the pink belly")
    }
}
