import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 3 — Süre, Öncül Ayrıştırıcı ve Undo Testleri")
struct Stage3ParserAndUndoTests {

    @Test("Türkçe ve İngilizce süre kısaltmaları dakikaya doğru çevrilir")
    func durationParsing() {
        #expect(DurationAndPredecessorParser.parseDurationMinutes("5g") == 2400)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("5d") == 2400)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("4s") == 240)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("4h") == 240)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("2hf") == 4800)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("0g") == 0)
        #expect(DurationAndPredecessorParser.formatDuration(2400) == "5g")
    }

    @Test("MS Project öncül sözdizimi (3, 3SS+2g, 4FF-1g) doğru ayrıştırılır")
    func predecessorParsing() {
        let parsed = DurationAndPredecessorParser.parsePredecessors("2, 3SS+2g, 4FF-1g")
        #expect(parsed.count == 3)
        #expect(parsed[0] == ParsedPredecessor(rowNumber: 2, type: .FS, lagMinutes: 0))
        #expect(parsed[1] == ParsedPredecessor(rowNumber: 3, type: .SS, lagMinutes: 960))
        #expect(parsed[2] == ParsedPredecessor(rowNumber: 4, type: .FF, lagMinutes: -480))
    }

    @Test("CommandUndoManager atomik geri al ve yinele yapar")
    @MainActor
    func undoRedoStack() {
        let um = CommandUndoManager()
        let s1 = ProjectSnapshot(tasks: [], dependencies: [], label: "Başlangıç")
        let s2 = ProjectSnapshot(tasks: [TaskItem(projectId: "p", name: "T1", startDate: 0, endDate: 0)], dependencies: [], label: "Ekle")

        um.pushUndo(snapshot: s1)
        #expect(um.canUndo == true)
        #expect(um.canRedo == false)

        let undone = um.undo(current: s2)
        #expect(undone == s1)
        #expect(um.canUndo == false)
        #expect(um.canRedo == true)

        let redone = um.redo(current: s1)
        #expect(redone == s2)
    }
}
