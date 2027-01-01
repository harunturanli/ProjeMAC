import AppKit
import ProjeMACCore
import SwiftUI

/// Menu item that runs a closure.
private final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, enabled: Bool = true, checked: Bool = false, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        isEnabled = enabled
        state = checked ? .on : .off
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func run() { handler() }
}

@MainActor
enum TaskContextMenu {
    /// Menu for the selected tasks.
    static func make(for vm: ProjectViewModel) -> NSMenu? {
        guard let task = vm.selectedTask else { return nil }
        let isSummary = task.taskType == .summary
        let count = vm.selectedTaskIds.count
        let several = count > 1
        let selected = vm.tasks.filter { vm.selectedTaskIds.contains($0.id) }
        let hasWork = selected.contains { $0.taskType != .summary }
        let menu = NSMenu()
        menu.autoenablesItems = false
        // Template images: macOS colors them itself for light, dark, highlighted and dimmed items
        func add(_ title: String, _ icon: String, enabled: Bool = true, _ handler: @escaping () -> Void) {
            let item = ActionMenuItem(title, enabled: enabled, handler: handler)
            item.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil)
            menu.addItem(item)
        }

        add(L("Kes"), "scissors") { vm.cutSelectedTasks() }
        add(L("Kopyala"), "doc.on.doc") { vm.copySelectedTasks() }
        add(L("Yapıştır"), "doc.on.clipboard", enabled: vm.canPasteTasks) { vm.pasteTasks() }
        menu.addItem(.separator())
        if !several { add(isSummary ? L("Altına Görev Ekle") : L("Görev Ekle"), "plus") { vm.addTask() } }
        add(L("Çoğalt"), "plus.square.on.square") { vm.duplicateSelectedTask() }
        menu.addItem(.separator())
        add(L("Yukarı Taşı"), "arrow.up", enabled: vm.canMoveSelectedTask(up: true)) { vm.moveSelectedTask(up: true) }
        add(L("Aşağı Taşı"), "arrow.down", enabled: vm.canMoveSelectedTask(up: false)) { vm.moveSelectedTask(up: false) }
        add(L("Girintile"), "increase.indent") { vm.indentSelectedTask() }
        add(L("Çıkıntıla"), "decrease.indent", enabled: selected.contains { $0.outlineLevel > 0 }) { vm.outdentSelectedTask() }
        menu.addItem(.separator())
        add(several ? L("Seçilenleri Sırayla Bağla") : L("Üstteki Görevle Bağla"), "link", enabled: several ? hasWork : !isSummary) { vm.linkWithPreviousTask() }
        add(L("Bağı Kaldır"), "personalhotspot.slash", enabled: vm.dependencies.contains { vm.selectedTaskIds.contains($0.successorId) }) { vm.unlinkSelectedTask() }

        let progress = NSMenuItem(title: L("İlerleme"), action: nil, keyEquivalent: "")
        progress.isEnabled = hasWork
        let steps = NSMenu()
        steps.autoenablesItems = false
        for percent in [0, 25, 50, 75, 100] {
            steps.addItem(ActionMenuItem("\(percent)%", checked: !several && Int(task.percentComplete) == percent) {
                vm.setPercentOfSelection(Double(percent))
            })
        }
        progress.submenu = steps
        menu.addItem(progress)
        menu.addItem(.separator())
        if isSummary && !several {
            add(task.isCollapsed ? L("Genişlet") : L("Daralt"), task.isCollapsed ? "chevron.down" : "chevron.right") { vm.setCollapsed(!task.isCollapsed, id: task.id) }
        }
        add(L("Tümünü Daralt"), "rectangle.compress.vertical") { vm.setAllCollapsed(true) }
        add(L("Tümünü Genişlet"), "rectangle.expand.vertical") { vm.setAllCollapsed(false) }
        menu.addItem(.separator())
        add(L("Görev Bilgisi"), "info.circle") { vm.inspectorOpen = true }
        add(several ? L("\(count) Görevi Sil") : (isSummary ? L("Alt Görevlerle Birlikte Sil") : L("Sil")), "trash") { vm.deleteSelectedTask() }
        return menu
    }
}
