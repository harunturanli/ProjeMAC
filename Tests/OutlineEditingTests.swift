import AppKit
import Foundation
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Günlük Düzenleme", .serialized)
@MainActor
struct OutlineEditingTests {
    /// 12 satırlık örnek proje; 2027-01-04 Pazartesi başlar.
    /// 0 Planlama | 1 Kapsam 2 Mimari 3 Onay | 4 Geliştirme | 5 Veri 6 Arayüz 7 Uygulama 8 Kılavuz | 9 Test | 10 Sistem 11 Yayın
    private func sample() async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.updateProjectSettings(name: "Deneme", startDate: day("2027-01-04") + 9 * 3_600, currencyCode: "TRY")
        vm.loadSampleProject()
        await settle(vm)
        return vm
    }

    private func day(_ text: String) -> Int64 { DateText.parse(text, defaultYear: 2027) ?? 0 }
    private func names(_ tasks: [TaskItem]) -> [String] { tasks.map(\.name) }
    private func dates(_ t: TaskItem) -> [String] { [DateText.format(t.startDate), DateText.format(t.endDate)] }

    /// Her görevin üst görevi ve WBS düzeyi satır sırasıyla uyumlu olmalı.
    private func expectConsistent(_ vm: ProjectViewModel) {
        var path: [TaskItem] = []
        for t in vm.tasks {
            while let last = path.last, last.outlineLevel >= t.outlineLevel { path.removeLast() }
            #expect(t.parentId == path.last?.id, "\(t.name)")
            #expect(t.wbsCode.split(separator: ".").count == t.outlineLevel + 1)
            path.append(t)
        }
        #expect(Set(vm.tasks.map(\.id)).count == vm.tasks.count)
    }

    // MARK: Tarih okuma

    @Test("Yazılan tarihler okunur, olmayan günler reddedilir")
    func dateParsing() {
        let expected = Int64(1_799_107_200) // 2027-01-05
        for text in ["5.1.2027", "05.01.2027", "05.01.27", "5/1/2027", "2027-01-05", " 5.1 ", "5.1."] {
            #expect(DateText.parse(text, defaultYear: 2027) == expected, "\(text)")
        }
        #expect(DateText.format(expected) == "05.01.2027")
        for text in ["", "yarın", "31.02.2027", "5.13.2027", "0.1.2027", "5", "1.2.3.4", "5..2027", "-5.1.2027"] {
            #expect(DateText.parse(text, defaultYear: 2027) == nil, "\(text)")
        }
    }

    // MARK: Katlama

    @Test("Daraltılan özet görevin altı gizlenir, dosyada saklanır ve dışa aktarımdan eksilmez")
    func collapse() async throws {
        let vm = await sample()
        vm.selectedTaskId = vm.tasks[6].id
        vm.setCollapsed(true, id: vm.tasks[4].id)
        await settle(vm)
        #expect(names(vm.visibleTasks) == names(vm.tasks.filter { !(5...8).contains($0.sortOrder) }))
        #expect(vm.filteredTasks.count == 12)
        #expect(vm.selectedTaskId == vm.tasks[4].id, "Gizlenen seçim özet göreve geçmeli")
        #expect(try reopen(vm).tasks.filter(\.isCollapsed).map(\.name) == ["Geliştirme"])

        vm.updateTaskName(id: vm.tasks[1].id, name: "X")
        vm.setCollapsed(false, id: vm.tasks[4].id)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks[1].name == "Kapsam ve gereksinimler")
        #expect(vm.visibleTasks.count == 12, "Geri alma katlamayı değiştirmemeli")

        vm.setAllCollapsed(true)
        #expect(names(vm.visibleTasks) == ["Planlama ve Analiz", "Geliştirme", "Test ve Yayın"])
        vm.setAllCollapsed(false)
        #expect(vm.visibleTasks.count == 12)
        vm.setCollapsed(true, id: vm.tasks[1].id)
        #expect(!vm.tasks[1].isCollapsed, "Yalnızca özet görev daralır")
    }

    @Test("Daraltılmış göreve ekleme onu açar; üstteki satır gizli alt görev değildir")
    func collapsedEdits() async {
        let vm = await sample()
        vm.setAllCollapsed(true)
        vm.selectedTaskId = vm.tasks[4].id
        vm.addTask()
        await settle(vm)
        #expect(vm.visibleTasks.contains { $0.id == vm.selectedTaskId })

        vm.selectedTaskId = nil
        vm.addTask() // en alta, üst düzey
        await settle(vm)
        let before = vm.dependencies.count
        vm.linkWithPreviousTask()
        #expect(vm.dependencies.count == before, "Üstteki görünen satır özet görev")
        vm.indentSelectedTask()
        await settle(vm)
        #expect(vm.visibleTasks.contains { $0.id == vm.selectedTaskId })
        expectConsistent(vm)
    }

    // MARK: Taşıma

    @Test("Yukarı/aşağı taşıma kardeşler arasında alt görevlerle birlikte yer değiştirir")
    func moveUpDown() async {
        let vm = await sample()
        let original = names(vm.tasks)
        let links = vm.dependencies.count
        vm.selectedTaskId = vm.tasks[4].id
        vm.moveSelectedTask(up: true)
        await settle(vm)
        #expect(names(vm.tasks) == Array(original[4...8] + original[0...3] + original[9...11]))
        #expect(vm.tasks[0].wbsCode == "1" && vm.tasks[5].wbsCode == "2")
        #expect(vm.dependencies.count == links)
        #expect(!vm.canMoveSelectedTask(up: true) && vm.canMoveSelectedTask(up: false))
        expectConsistent(vm)
        vm.moveSelectedTask(up: false)
        await settle(vm)
        #expect(names(vm.tasks) == original)
        vm.selectedTaskId = vm.tasks[3].id
        #expect(!vm.canMoveSelectedTask(up: false), "Bir özetin son görevi aşağı taşınca diğer faza geçmez")
        vm.performUndo(); vm.performUndo()
        await settle(vm)
        #expect(names(vm.tasks) == original)
    }

    @Test("Sürüklenen görev bırakıldığı faza girer, alt görevleri birlikte gider, kendi içine bırakılamaz")
    func dragMove() async {
        let vm = await sample()
        let ids = vm.tasks.map(\.id)
        vm.moveTasks(ids: [ids[8]], before: ids[10]) // Kılavuz → Test fazının başı
        await settle(vm)
        #expect(vm.tasks[9].id == ids[8] && vm.tasks[9].parentId == ids[9] && vm.tasks[9].wbsCode == "3.1")
        expectConsistent(vm)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.map(\.id) == ids)

        vm.moveTasks(ids: [ids[4]], before: ids[0])
        await settle(vm)
        #expect(Array(vm.tasks.map(\.id).prefix(6)) == Array(ids[4...8]) + [ids[0]])
        expectConsistent(vm)
        vm.performUndo()
        await settle(vm)

        #expect(!vm.canMoveTasks(ids: [ids[4]], before: ids[6]))
        #expect(!vm.canMoveTasks(ids: [ids[6]], before: ids[6]) && !vm.canMoveTasks(ids: [ids[6]], before: ids[7]), "Yeri değişmiyor")
        vm.moveTasks(ids: [ids[1]], before: nil)
        await settle(vm)
        #expect(vm.tasks.last?.id == ids[1] && vm.tasks.last?.parentId == ids[9], "Düzeyini korur")
        expectConsistent(vm)

        vm.filterMode = .critical
        #expect(!vm.canMoveTasks(ids: [ids[2]], before: ids[0]), "Süzülmüş listede sürükleme kapalı")
    }

    @Test("Daraltılmış fazın altına bırakılan görev fazın içinde kaybolmaz")
    func dragBelowCollapsed() async {
        let vm = await sample()
        let ids = vm.tasks.map(\.id)
        vm.setCollapsed(true, id: ids[9])
        vm.moveTasks(ids: [ids[5]], before: nil)
        await settle(vm)
        #expect(vm.tasks.last?.id == ids[5] && vm.tasks.last?.outlineLevel == 0)
        #expect(vm.visibleTasks.last?.id == ids[5])
        expectConsistent(vm)
    }

    // MARK: Çoğaltma

    @Test("Çoğaltılan faz alt görevleri, iç bağları ve kaynaklarıyla kopyalanır; ilerleme sıfırlanır")
    func duplicate() async throws {
        let vm = await sample()
        let deps = vm.dependencies.count
        vm.selectedTaskId = vm.tasks[0].id
        vm.duplicateSelectedTask()
        await settle(vm)
        #expect(vm.tasks.count == 16)
        #expect(names(Array(vm.tasks[4...7])) == ["Planlama ve Analiz (kopya)", "Kapsam ve gereksinimler", "Teknik mimari", "Tasarım onayı"])
        #expect(vm.selectedTaskId == vm.tasks[4].id)
        #expect(vm.tasks[1].percentComplete == 50 && vm.tasks[5].percentComplete == 0)
        #expect(vm.dependencies.count == deps + 2, "Yalnızca iç bağlar")
        #expect(vm.assignments.count == 9)
        #expect(vm.tasks[5].calculatedCost == vm.tasks[1].calculatedCost)
        #expect(vm.violations.isEmpty)
        expectConsistent(vm)
        let saved = try reopen(vm)
        #expect(saved.tasks.count == 16 && saved.assignments.count == 9)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.count == 12 && vm.dependencies.count == deps && vm.assignments.count == 7)
    }

    // MARK: Tarih yazma

    @Test("Başlangıç yazmak görevi o güne taşır; tatil günü sonraki iş gününe kayar")
    func typedStart() async {
        let vm = await sample()
        let id = vm.tasks[1].id // 04.01 – 06.01
        vm.updateTaskStart(id: id, text: "11.1")
        await settle(vm)
        #expect(dates(vm.tasks[1]) == ["11.01.2027", "13.01.2027"])
        #expect(vm.tasks[1].constraintType == .SNET && vm.toastMessage?.contains("Başlangıç") != true)
        vm.updateTaskStart(id: id, text: "16.01.2027") // Cumartesi
        await settle(vm)
        #expect(dates(vm.tasks[1])[0] == "18.01.2027")
        #expect(vm.toastMessage?.contains("18.01.2027") == true)
        vm.performUndo(); vm.performUndo()
        await settle(vm)
        #expect(dates(vm.tasks[1])[0] == "04.01.2027" && vm.tasks[1].constraintType == .ASAP)
    }

    @Test("Öncülün izin vermediği tarih yazılınca neden uygulanmadığı söylenir")
    func typedStartBlocked() async {
        let vm = await sample()
        vm.updateTaskStart(id: vm.tasks[2].id, text: "05.01.2027") // öncülü 06.01'de bitiyor
        await settle(vm)
        #expect(dates(vm.tasks[2])[0] == "07.01.2027")
        #expect(vm.toastMessage?.contains("öncüller") == true)
    }

    @Test("Bitiş yazmak süreyi değiştirir; geçersiz giriş hiçbir şeyi değiştirmez")
    func typedEnd() async {
        let vm = await sample()
        let id = vm.tasks[1].id
        vm.updateTaskEnd(id: id, text: "08.01.2027")
        await settle(vm)
        #expect(vm.tasks[1].durationMinutes == 5 * 480)
        #expect(dates(vm.tasks[1]) == ["04.01.2027", "08.01.2027"])
        vm.updateTaskEnd(id: id, text: "04.01.2027")
        await settle(vm)
        #expect(vm.tasks[1].durationMinutes == 480)
        vm.updateTaskEnd(id: id, text: "10.01.2027") // Pazar → Cuma
        await settle(vm)
        #expect(dates(vm.tasks[1])[1] == "08.01.2027")

        let before = vm.tasks
        vm.updateTaskEnd(id: id, text: "01.01.2027")
        vm.updateTaskEnd(id: id, text: "bilmem")
        vm.updateTaskStart(id: id, text: "")
        vm.updateTaskEnd(id: id, text: "08.01.2027") // aynı gün
        vm.updateTaskStart(id: vm.tasks[0].id, text: "20.01.2027") // özet görev
        await settle(vm)
        #expect(vm.tasks == before)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks[1].durationMinutes == 480, "Reddedilen girişler geri alma adımı oluşturmamalı")
    }

    // MARK: Tablo

    private func table(in view: NSView?) -> KeyboardWBSTableView? {
        if let t = view as? KeyboardWBSTableView { return t }
        return view?.subviews.lazy.compactMap { table(in: $0) }.first
    }

    @Test("Ok işaretine tıklamak ve sol/sağ ok tuşu özet görevi daraltır, adı bozulmaz; sağ tık menüsü satırı seçer")
    func tableInteraction() async throws {
        let vm = await sample()
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1400, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let host = NSHostingView(rootView: WBSTableView(vm: vm))
        host.sizingOptions = []
        window.contentView = host
        func pump() async throws { for _ in 0..<8 { host.layoutSubtreeIfNeeded(); window.displayIfNeeded(); try await Task.sleep(for: .milliseconds(50)) } }
        try await pump()
        let table = try #require(table(in: host))
        let column = table.column(withIdentifier: NSUserInterfaceItemIdentifier("name"))
        func event(_ type: NSEvent.EventType, row: Int, x: CGFloat) throws -> NSEvent {
            let cell = table.frameOfCell(atColumn: column, row: row)
            return try #require(NSEvent.mouseEvent(
                with: type, location: table.convert(NSPoint(x: cell.minX + x, y: cell.midY), to: nil), modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ))
        }
        #expect(table.numberOfRows == 12)
        table.mouseDown(with: try event(.leftMouseDown, row: 4, x: 7))
        try await pump()
        #expect(table.numberOfRows == 8)
        let cell = try #require(table.view(atColumn: column, row: 4, makeIfNecessary: true) as? NSTextField)
        #expect(cell.stringValue == "▸ Geliştirme")

        window.makeFirstResponder(table)
        table.editColumn(column, row: 4, with: nil, select: true)
        window.makeFirstResponder(table)
        try await pump()
        #expect(vm.tasks[4].name == "Geliştirme")

        func press(_ code: UInt16) throws {
            table.keyDown(with: try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [.function, .numericPad], timestamp: 0, windowNumber: window.windowNumber,
                context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code
            )))
        }
        vm.selectedTaskId = vm.tasks[4].id
        try await pump()
        try press(124)
        try await pump()
        #expect(table.numberOfRows == 12)
        try press(123)
        try await pump()
        #expect(table.numberOfRows == 8)

        // Sürükle-bırak: Kılavuz satırını en üste
        vm.setAllCollapsed(false)
        try await pump()
        let guide = vm.tasks[8].id
        let drag = FakeDrag(source: table)
        let item = try #require(table.dataSource?.tableView?(table, pasteboardWriterForRow: 8) as? NSPasteboardItem)
        drag.draggingPasteboard.clearContents()
        drag.draggingPasteboard.writeObjects([item])
        #expect(table.dataSource?.tableView?(table, validateDrop: drag, proposedRow: 8, proposedDropOperation: .on) == [])
        #expect(table.dataSource?.tableView?(table, validateDrop: drag, proposedRow: 0, proposedDropOperation: .on) == .move)
        #expect(table.dataSource?.tableView?(table, acceptDrop: drag, row: 0, dropOperation: .above) == true)
        await settle(vm)
        #expect(vm.tasks[0].id == guide && vm.tasks[0].outlineLevel == 0)
        vm.performUndo()
        await settle(vm)
        try await pump()

        let menu = try #require(table.menu(for: try event(.rightMouseDown, row: 1, x: 60)))
        #expect(vm.selectedTaskId == vm.tasks[1].id)
        let duplicate = try #require(menu.items.firstIndex { $0.title == "Çoğalt" })
        menu.performActionForItem(at: duplicate)
        await settle(vm)
        #expect(vm.tasks[2].name == "Kapsam ve gereksinimler (kopya)")
        #expect(menu.items.first { $0.title == "Yukarı Taşı" }?.isEnabled == false)
    }
}

/// Fare olmadan bırakma işlemi için sürükleme bilgisi.
@MainActor
private final class FakeDrag: NSObject, @preconcurrency NSDraggingInfo {
    let draggingSource: Any?
    let draggingPasteboard = NSPasteboard(name: .init("projemac-test-\(UUID().uuidString)"))
    @MainActor init(source: Any) { draggingSource = source }
    var draggingDestinationWindow: NSWindow? { nil }
    var draggingSourceOperationMask: NSDragOperation { .move }
    var draggingLocation: NSPoint { .zero }
    var draggedImageLocation: NSPoint { .zero }
    var draggedImage: NSImage? { nil }
    var draggingSequenceNumber: Int { 1 }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    var draggingFormation: NSDraggingFormation = .default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    func enumerateDraggingItems(
        options enumOpts: NSDraggingItemEnumerationOptions, for view: NSView?, classes classArray: [AnyClass],
        searchOptions: [NSPasteboard.ReadingOptionKey: Any], using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void
    ) {}
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func resetSpringLoading() {}
}
