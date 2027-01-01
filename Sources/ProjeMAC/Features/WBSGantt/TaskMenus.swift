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
        func add(_ title: String, enabled: Bool = true, _ handler: @escaping () -> Void) {
            menu.addItem(ActionMenuItem(title, enabled: enabled, handler: handler))
        }

        add(L("Kes")) { vm.cutSelectedTasks() }
        add(L("Kopyala")) { vm.copySelectedTasks() }
        add(L("Yapıştır"), enabled: vm.canPasteTasks) { vm.pasteTasks() }
        menu.addItem(.separator())
        if !several { add(isSummary ? L("Altına Görev Ekle") : L("Görev Ekle")) { vm.addTask() } }
        add(L("Çoğalt")) { vm.duplicateSelectedTask() }
        menu.addItem(.separator())
        add(L("Yukarı Taşı"), enabled: vm.canMoveSelectedTask(up: true)) { vm.moveSelectedTask(up: true) }
        add(L("Aşağı Taşı"), enabled: vm.canMoveSelectedTask(up: false)) { vm.moveSelectedTask(up: false) }
        add(L("Girintile")) { vm.indentSelectedTask() }
        add(L("Çıkıntıla"), enabled: selected.contains { $0.outlineLevel > 0 }) { vm.outdentSelectedTask() }
        menu.addItem(.separator())
        add(several ? L("Seçilenleri Sırayla Bağla") : L("Üstteki Görevle Bağla"), enabled: several ? hasWork : !isSummary) { vm.linkWithPreviousTask() }
        add(L("Bağı Kaldır"), enabled: vm.dependencies.contains { vm.selectedTaskIds.contains($0.successorId) }) { vm.unlinkSelectedTask() }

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
            add(task.isCollapsed ? L("Genişlet") : L("Daralt")) { vm.setCollapsed(!task.isCollapsed, id: task.id) }
        }
        add(L("Tümünü Daralt")) { vm.setAllCollapsed(true) }
        add(L("Tümünü Genişlet")) { vm.setAllCollapsed(false) }
        menu.addItem(.separator())
        add(L("Görev Bilgisi")) { vm.inspectorOpen = true }
        add(several ? L("\(count) Görevi Sil") : (isSummary ? L("Alt Görevlerle Birlikte Sil") : L("Sil"))) { vm.deleteSelectedTask() }
        return menu
    }
}

/// "Görev" in the menu bar, for the project in the front window.
struct TaskCommands: Commands {
    /// Rebuilds the menus when it changes
    let language: AppLanguage

    var body: some Commands {
        CommandMenu(L("Görev")) {
            Button(L("Çoğalt")) { ProjectWindows.keyViewModel?.duplicateSelectedTask() }
                .keyboardShortcut("d", modifiers: .command)
            Button(L("Yukarı Taşı")) { ProjectWindows.keyViewModel?.moveSelectedTask(up: true) }
                .keyboardShortcut(.upArrow, modifiers: [.command, .control])
            Button(L("Aşağı Taşı")) { ProjectWindows.keyViewModel?.moveSelectedTask(up: false) }
                .keyboardShortcut(.downArrow, modifiers: [.command, .control])
            Divider()
            Button(L("Tümünü Daralt")) { ProjectWindows.keyViewModel?.setAllCollapsed(true) }
            Button(L("Tümünü Genişlet")) { ProjectWindows.keyViewModel?.setAllCollapsed(false) }
        }
        CommandMenu(L("Müşteri")) {
            Section(L("Maliyetsiz Müşteri Çıktısı")) { CustomerExportButtons { ProjectWindows.keyViewModel } }
            Button(L("Firma ve Müşteri Bilgileri…")) { ProjectWindows.keyViewModel?.customerInfoOpen = true }
        }
    }
}
