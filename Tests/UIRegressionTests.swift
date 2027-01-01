import AppKit
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

/// Görünümleri ekranda gösterilmeyen bir pencerede gerçek AppKit yerleşimiyle dener.
@Suite("Regresyonlar — Ekran", .serialized)
@MainActor
struct UIRegressionTests {

    private func host(_ view: some View) async throws -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1400, height: 860), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: view)
        hosting.sizingOptions = []
        window.contentView = hosting
        try await pump(window)
        return window
    }

    private func pump(_ window: NSWindow) async throws {
        for _ in 0..<8 {
            window.contentView?.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            try await Task.sleep(for: .milliseconds(60))
        }
    }

    private func table(in view: NSView?) -> KeyboardWBSTableView? {
        guard let view else { return nil }
        if let found = view as? KeyboardWBSTableView { return found }
        for sub in view.subviews { if let found = table(in: sub) { return found } }
        return nil
    }

    private func addTasks(_ count: Int, to document: ProjectDocument) throws {
        let extra = (0..<count).map {
            TaskItem(projectId: document.projectId, sortOrder: 10 + $0, name: "Görev \($0)", startDate: Fixture.monday, endDate: Fixture.monday)
        }
        try TaskRepository(db: document.database).saveTasks(extra)
    }

    @Test("50 görevli projede tablo pencerenin içinde kalır")
    func manyTasksStayInsideWindow() async throws {
        let document = ProjectDocument()
        try addTasks(46, to: document)
        let window = try await host(MainWorkspaceShellView(document: document))
        defer { window.close() }
        let scroll = try #require(table(in: window.contentView)?.enclosingScrollView)
        let content = try #require(window.contentView)
        #expect(scroll.frame.height > 0)
        #expect(scroll.convert(scroll.bounds, to: nil).height <= content.frame.height)
    }

    @Test("Tablonun ilk satırı başlığın altında kalmaz")
    func firstRowIsBelowHeader() async throws {
        let window = try await host(MainWorkspaceShellView(document: ProjectDocument()))
        defer { window.close() }
        let table = try #require(table(in: window.contentView))
        let header = try #require(table.headerView)
        try #require(table.numberOfRows > 0)
        // Pencere koordinatında y yukarı doğru artar.
        let rowTop = table.convert(table.rect(ofRow: 0), to: nil).maxY
        let headerBottom = header.convert(header.bounds, to: nil).minY
        #expect(rowTop <= headerBottom + 1)
    }

    @Test("Kaydırınca tablo ile Gantt aynı satırı gösterir")
    func scrollingKeepsTableAndGanttAligned() async throws {
        let vm = await makeViewModel()
        for i in 0..<100 {
            vm.tasks.append(TaskItem(projectId: vm.project.id, name: "G\(i)", startDate: Fixture.monday, endDate: Fixture.monday))
        }
        await settle(vm)
        let window = try await host(SplitWBSGanttView(vm: vm))
        defer { window.close() }
        let table = try #require(table(in: window.contentView))
        let header = try #require(table.headerView)
        let scroll = try #require(table.enclosingScrollView)
        /// Başlığın hemen altındaki içerik konumu; Gantt aynı değeri syncedScrollY'den alır.
        func contentOffset() -> CGFloat { table.convert(NSPoint(x: 0, y: header.bounds.maxY), from: header).y }

        #expect(abs(contentOffset() - vm.syncedScrollY) <= 1.5)
        vm.syncedScrollY = 520
        try await pump(window)
        #expect(abs(contentOffset() - 520) <= 1.5)
        scroll.contentView.scroll(to: NSPoint(x: 0, y: 260 - scroll.contentView.contentInsets.top))
        try await pump(window)
        #expect(abs(vm.syncedScrollY - 260) <= 1.5)
        #expect(abs(contentOffset() - 260) <= 1.5)
    }

    @Test("Tablonun satırları Gantt satırlarıyla aynı yükseklikte başlar", arguments: [1400.0, 1024.0])
    func rowsLineUpWithGantt(width: Double) async throws {
        let window = try await host(SplitWBSGanttView(vm: await makeViewModel()))
        defer { window.close() }
        window.setContentSize(NSSize(width: width, height: 700))
        try await pump(window)
        let table = try #require(table(in: window.contentView))
        let content = try #require(window.contentView)
        let firstRowTop = table.convert(table.rect(ofRow: 0), to: nil).maxY
        let secondRowTop = table.convert(table.rect(ofRow: 1), to: nil).maxY
        #expect(abs(firstRowTop - (content.frame.height - GanttTimelineHeader.height)) <= 1)
        #expect(abs(firstRowTop - secondRowTop - WBSTableView.rowHeight) <= 0.5)
    }

    @Test("Bildirim çıkması hücrede yazılan metni silmez")
    func toastDoesNotCancelEditing() async throws {
        let vm = await makeViewModel()
        let window = try await host(WBSTableView(vm: vm))
        defer { window.close() }
        let table = try #require(table(in: window.contentView))
        let column = table.column(withIdentifier: NSUserInterfaceItemIdentifier("name"))
        window.makeFirstResponder(table)
        table.editColumn(column, row: 1, with: nil, select: true)
        let editor = try #require(window.firstResponder as? NSTextView)
        editor.insertText("YARIM", replacementRange: NSRange(location: NSNotFound, length: 0))
        vm.showToast("bildirim")
        try await pump(window)
        let stillEditing = (window.firstResponder as? NSTextView)?.string.contains("YARIM") == true
        #expect(stillEditing || vm.tasks[1].name.contains("YARIM"))
    }

    @Test("ESC komut paletini kapatır")
    func escapeClosesPalette() async throws {
        let vm = await makeViewModel()
        vm.commandPaletteOpen = true
        let window = try await host(CommandPaletteView(vm: vm))
        defer { window.close() }
        let event = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
            context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53
        ))
        if !window.performKeyEquivalent(with: event) { window.sendEvent(event) }
        try await pump(window)
        #expect(vm.commandPaletteOpen == false)
    }

    @Test("Düzenleme sırasında ertelenen yenileme, düzenleme bitince yapılır")
    func tableCatchesUpAfterEditing() async throws {
        let vm = await makeViewModel()
        let window = try await host(WBSTableView(vm: vm))
        defer { window.close() }
        let table = try #require(table(in: window.contentView))
        let column = table.column(withIdentifier: NSUserInterfaceItemIdentifier("name"))
        window.makeFirstResponder(table)
        table.editColumn(column, row: 1, with: nil, select: true)
        vm.addTask(type: .milestone)
        try await pump(window)
        #expect(table.numberOfRows == 4)
        window.makeFirstResponder(table)
        try await pump(window)
        #expect(table.numberOfRows == 5)
    }

    @Test("Başka yerden seçilen görev tabloda görünür hale gelir")
    func externalSelectionScrollsIntoView() async throws {
        let vm = await makeViewModel()
        for i in 0..<100 {
            vm.tasks.append(TaskItem(projectId: vm.project.id, name: "G\(i)", startDate: Fixture.monday, endDate: Fixture.monday))
        }
        await settle(vm)
        let window = try await host(SplitWBSGanttView(vm: vm))
        defer { window.close() }
        let table = try #require(table(in: window.contentView))
        #expect(!table.rows(in: table.visibleRect).contains(90))
        vm.selectedTaskId = vm.tasks[90].id
        try await pump(window)
        #expect(table.rows(in: table.visibleRect).contains(90))
    }

    @Test("Gantt üzerinde tekerlek dikey kaydırır ve içeriğin sonunda durur")
    func wheelOverGanttScrollsVertically() async throws {
        let vm = await makeViewModel()
        for i in 0..<100 {
            vm.tasks.append(TaskItem(projectId: vm.project.id, name: "G\(i)", startDate: Fixture.monday, endDate: Fixture.monday))
        }
        await settle(vm)
        let window = try await host(SplitWBSGanttView(vm: vm))
        defer { window.close() }
        let overGantt = NSPoint(x: 1200, y: 400)

        NSApp.sendEvent(FakeScrollEvent(window: window, location: overGantt, deltaX: 0, deltaY: -260))
        #expect(vm.syncedScrollY == 260)
        NSApp.sendEvent(FakeScrollEvent(window: window, location: overGantt, deltaX: -50, deltaY: -5))
        #expect(vm.syncedScrollY == 260)
        NSApp.sendEvent(FakeScrollEvent(window: window, location: overGantt, deltaX: 0, deltaY: -99_999))
        let contentHeight = CGFloat(vm.tasks.count) * WBSTableView.rowHeight
        #expect(vm.syncedScrollY > 260 && vm.syncedScrollY < contentHeight)
        try await pump(window)
        let table = try #require(table(in: window.contentView))
        #expect(table.rows(in: table.visibleRect).contains(vm.tasks.count - 1))
        NSApp.sendEvent(FakeScrollEvent(window: window, location: overGantt, deltaX: 0, deltaY: 99_999))
        #expect(vm.syncedScrollY == 0)
    }
}

/// NSEvent offers no way to create a scroll event that belongs to a window.
private final class FakeScrollEvent: NSEvent {
    private let target: NSWindow
    private let point: NSPoint
    private let dx: CGFloat
    private let dy: CGFloat

    init(window: NSWindow, location: NSPoint, deltaX: CGFloat, deltaY: CGFloat) {
        target = window
        point = location
        dx = deltaX
        dy = deltaY
        super.init()
    }

    required init?(coder: NSCoder) { nil }

    override var type: NSEvent.EventType { .scrollWheel }
    override var window: NSWindow? { target }
    override var windowNumber: Int { target.windowNumber }
    override var locationInWindow: NSPoint { point }
    override var scrollingDeltaX: CGFloat { dx }
    override var scrollingDeltaY: CGFloat { dy }
    override var hasPreciseScrollingDeltas: Bool { true }
}
