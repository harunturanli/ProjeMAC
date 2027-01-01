import AppKit
import Foundation
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Çoklu Seçim ve Pano", .serialized)
@MainActor
struct ClipboardTests {
    /// 0 Planlama | 1 Kapsam 2 Mimari 3 Onay | 4 Geliştirme | 5 Veri 6 Arayüz 7 Uygulama 8 Kılavuz | 9 Test | 10 Sistem 11 Yayın
    private func sample() async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        vm.pasteboard = NSPasteboard(name: .init("projemac-test-\(UUID().uuidString)")) // kullanıcının panosuna dokunma
        await settle(vm)
        vm.loadSampleProject()
        await settle(vm)
        return vm
    }

    private func names(_ vm: ProjectViewModel) -> [String] { vm.tasks.map(\.name) }
    private func links(_ vm: ProjectViewModel) -> Set<String> {
        Set(vm.dependencies.map { "\($0.predecessorId)>\($0.successorId):\($0.type.rawValue)\($0.lagMinutes)" })
    }

    private func expectConsistent(_ vm: ProjectViewModel) {
        var path: [TaskItem] = []
        for t in vm.tasks {
            while let last = path.last, last.outlineLevel >= t.outlineLevel { path.removeLast() }
            #expect(t.parentId == path.last?.id, "\(t.name)")
            path.append(t)
        }
        #expect(Set(vm.tasks.map(\.id)).count == vm.tasks.count)
    }

    @Test("Kopyala/yapıştır yeni görevler ekler: iç bağ ve kaynak gelir, ilerleme sıfırlanır")
    func copyPaste() async throws {
        let vm = await sample()
        let ids = vm.tasks.map(\.id)
        let before = (vm.dependencies.count, vm.assignments.count)
        vm.select([ids[1], ids[2]], primary: ids[1])
        vm.copySelectedTasks()
        #expect(vm.tasks.count == 12)
        #expect(vm.pasteboard.string(forType: .string)?.components(separatedBy: "\n").count == 3)
        vm.selectedTaskId = ids[10]
        vm.pasteTasks()
        await settle(vm)
        #expect(Array(names(vm)[11...12]) == ["Kapsam ve gereksinimler", "Teknik mimari"])
        #expect(vm.tasks[11].parentId == ids[9] && vm.tasks[11].percentComplete == 0)
        #expect(vm.selectedTaskIds == [vm.tasks[11].id, vm.tasks[12].id])
        #expect(vm.dependencies.count == before.0 + 1, "Yalnızca iki kopya arasındaki bağ")
        #expect(vm.assignments.count == before.1 + 2)
        #expect(vm.resources.count == Set(vm.resources.map(\.name)).count, "Kaynak ikilenmemeli")
        expectConsistent(vm)
        #expect(try reopen(vm).tasks.count == 14)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.map(\.id) == ids && vm.assignments.count == before.1)
    }

    @Test("Kes/yapıştır taşır: ilerleme ve dış bağlar korunur; ikinci yapıştırma kopyadır")
    func cutPaste() async {
        let vm = await sample()
        let ids = vm.tasks.map(\.id)
        let original = links(vm)
        vm.selectedTaskId = ids[1]
        vm.cutSelectedTasks()
        await settle(vm)
        #expect(vm.tasks.count == 11 && links(vm) != original)
        vm.selectedTaskId = ids[8]
        vm.pasteTasks()
        await settle(vm)
        #expect(vm.tasks[8].id == ids[1] && vm.tasks[8].percentComplete == 50 && vm.tasks[8].parentId == ids[4])
        #expect(links(vm) == original)
        vm.pasteTasks()
        await settle(vm)
        #expect(vm.tasks.count == 13 && vm.tasks[9].id != ids[1] && vm.tasks[9].percentComplete == 0)
        expectConsistent(vm)
        vm.performUndo(); vm.performUndo(); vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.map(\.id) == ids && links(vm) == original)
        vm.pasteTasks() // kesme geri alındı: görev zaten var
        await settle(vm)
        #expect(vm.tasks.count == 13)
        expectConsistent(vm)
    }

    @Test("Başka projeye yapıştırılan faz kaynağını da getirir, aynı adlı kaynağı ikilemez")
    func betweenProjects() async throws {
        let source = await sample()
        let target = ProjectViewModel(document: ProjectDocument())
        target.pasteboard = source.pasteboard
        await settle(target)
        source.selectedTaskId = source.tasks[0].id
        source.copySelectedTasks()
        target.pasteTasks()
        await settle(target)
        #expect(names(target) == Array(names(source)[0...3]))
        #expect(target.tasks.allSatisfy { $0.projectId == target.project.id })
        #expect(target.dependencies.count == 2 && target.assignments.count == 2)
        let resources = target.resources.count
        #expect(resources > 0)
        target.pasteTasks()
        await settle(target)
        #expect(target.tasks.count == 8 && target.resources.count == resources)
        expectConsistent(target)
        let saved = try reopen(target)
        #expect(saved.tasks.count == 8 && saved.assignments.count == 4)
    }

    @Test("Panoda görev yoksa yapıştırma hiçbir şey yapmaz")
    func foreignClipboard() async {
        let vm = await sample()
        vm.pasteboard.clearContents()
        vm.pasteboard.setString("merhaba", forType: .string)
        #expect(!vm.canPasteTasks)
        let before = vm.tasks
        vm.pasteTasks()
        await settle(vm)
        #expect(vm.tasks == before)
    }

    @Test("Toplu işlemler seçilen her görevi etkiler ve tek adımda geri alınır")
    func bulk() async {
        let vm = await sample()
        let ids = vm.tasks.map(\.id)
        let original = names(vm)
        func undone() async { vm.performUndo(); await settle(vm); #expect(vm.tasks.map(\.id) == ids) }

        vm.select([ids[0], ids[1], ids[6]], primary: ids[6]) // 1 zaten 0'ın altında
        vm.deleteSelectedTask()
        await settle(vm)
        #expect(names(vm) == Array(original[4...5] + original[7...11]))
        await undone()

        vm.select([ids[1], ids[6]], primary: ids[1])
        vm.duplicateSelectedTask()
        await settle(vm)
        #expect(vm.tasks.count == 14 && vm.tasks[2].name.hasSuffix("(kopya)") && vm.tasks[8].name.hasSuffix("(kopya)"))
        #expect(vm.selectedTaskIds == [vm.tasks[2].id, vm.tasks[8].id])
        await undone()

        vm.select([ids[0], ids[5], ids[6]], primary: ids[5])
        vm.setPercentOfSelection(75)
        await settle(vm)
        #expect(vm.tasks[5].percentComplete == 75 && vm.tasks[6].percentComplete == 75 && vm.tasks[7].percentComplete == 0)
        await undone()
        #expect(vm.tasks[5].percentComplete == 0)

        vm.select([ids[5], ids[6]], primary: ids[5])
        vm.moveSelectedTask(up: false)
        await settle(vm)
        #expect(Array(vm.tasks.map(\.id)[5...7]) == [ids[7], ids[5], ids[6]])
        #expect(vm.selectedTaskIds == [ids[5], ids[6]], "Seçim korunmalı")
        await undone()
        vm.select([ids[5], ids[7]], primary: ids[5])
        #expect(!vm.canMoveSelectedTask(up: false), "Arada seçilmemiş görev var")

        vm.select([ids[6], ids[7]], primary: ids[6])
        vm.indentSelectedTask()
        await settle(vm)
        #expect(vm.tasks[6].parentId == ids[5] && vm.tasks[7].parentId == ids[5], "İkisi de aynı görevin altına girer")
        expectConsistent(vm)
        vm.outdentSelectedTask()
        await settle(vm)
        #expect(vm.tasks[6].parentId == ids[4] && vm.tasks[7].parentId == ids[4])
        vm.performUndo()
        await undone()

        vm.moveTasks(ids: [ids[1], ids[8]], before: ids[10])
        await settle(vm)
        #expect(vm.tasks.filter { $0.parentId == ids[9] }.map(\.id) == [ids[1], ids[8], ids[10], ids[11]])
        expectConsistent(vm)
        await undone()
    }

    @Test("Seçilen görevler satır sırasıyla birbirine bağlanır")
    func linkChain() async {
        let vm = await sample()
        vm.selectedTaskId = nil
        for _ in 0..<3 { vm.selectedTaskId = nil; vm.addTask() }
        await settle(vm)
        let new = Array(vm.tasks.map(\.id).suffix(3))
        let before = vm.dependencies.count
        vm.select(Set(new), primary: new[2])
        vm.linkWithPreviousTask()
        await settle(vm)
        #expect(vm.dependencies.count == before + 2)
        #expect(vm.dependencies.contains { $0.predecessorId == new[0] && $0.successorId == new[1] })
        #expect(vm.dependencies.contains { $0.predecessorId == new[1] && $0.successorId == new[2] })
        vm.unlinkSelectedTask()
        await settle(vm)
        #expect(vm.dependencies.count == before)
    }

    @Test("Tablodaki çoklu seçim modele, modeldeki tabloya yansır; Düzen menüsü komutları çalışır")
    func tableSelection() async throws {
        let vm = await sample()
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1400, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let host = NSHostingView(rootView: WBSTableView(vm: vm))
        host.sizingOptions = []
        window.contentView = host
        func pump() async throws { for _ in 0..<8 { host.layoutSubtreeIfNeeded(); window.displayIfNeeded(); try await Task.sleep(for: .milliseconds(50)) } }
        func find(_ view: NSView?) -> KeyboardWBSTableView? {
            if let t = view as? KeyboardWBSTableView { return t }
            return view?.subviews.lazy.compactMap { find($0) }.first
        }
        try await pump()
        let table = try #require(find(host))
        table.selectRowIndexes([1, 2, 6], byExtendingSelection: false)
        try await pump()
        #expect(vm.selectedTaskIds == Set([1, 2, 6].map { vm.tasks[$0].id }))
        #expect(table.selectedRowIndexes == [1, 2, 6], "Yenileme seçimi bozmamalı")
        vm.select([vm.tasks[3].id, vm.tasks[5].id], primary: vm.tasks[5].id)
        try await pump()
        #expect(table.selectedRowIndexes == [3, 5])

        let paste = NSMenuItem(title: "", action: #selector(KeyboardWBSTableView.paste(_:)), keyEquivalent: "")
        #expect(!table.validateMenuItem(paste))
        table.copy(nil)
        #expect(table.validateMenuItem(paste))
        table.paste(nil)
        await settle(vm)
        try await pump()
        #expect(table.numberOfRows == 14 && table.selectedRowIndexes == [6, 7])
        table.delete(nil)
        await settle(vm)
        try await pump()
        #expect(table.numberOfRows == 12)
    }
}
