import AppKit
import ProjeMACCore
import SwiftUI

/// The menu bar: ProjeMAC, File, Edit, View, Project, Tools, Window and Help. macOS supplies the standard items;
/// every command here acts on the project in the front window and is dimmed when it cannot do anything there.
struct MainMenuCommands: Commands {
    /// Rebuilds the menus when it changes
    let language: AppLanguage
    let state: MenuSnapshot

    private var vm: ProjectViewModel? { ProjectWindows.keyViewModel }

    /// The dots say that the command asks for something first.
    private func dialog(_ title: String) -> String { L("\(title)…") }

    var body: some Commands {
        appCommands
        fileCommands
        backupCommands
        editCommands
        viewCommands
        projectCommands
        toolCommands
        helpCommands
    }

    // MARK: ProjeMAC

    /// In the app menu, where macOS users look for it, and under Help
    private var updateButton: some View {
        Button(L("Güncellemeleri Kontrol Et…")) { Task { await AppUpdater.shared.check(userInitiated: true) } }
    }

    private var appCommands: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button(L("ProjeMAC Hakkında")) { AboutPanel.show() }
            updateButton
        }
    }

    // MARK: File

    @CommandsBuilder
    private var fileCommands: some Commands {
        CommandGroup(replacing: .printItem) {
            Button(L("Yazdır…")) { vm?.printPlan() }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(state.isEmpty)
        }
        CommandGroup(replacing: .importExport) {
            Menu(L("İçe Aktar")) {
                Button(dialog("MS Project (XML)")) { vm?.importMSPDIXMLDialog() }
                Button(dialog("MS Project (.mpp)")) { vm?.importMPPDialog() }
                Button(dialog("Excel (CSV)")) { vm?.importCSVDialog() }
            }
            .disabled(!state.hasProject)
            Menu(L("Dışa Aktar")) {
                Button(dialog("PDF")) { vm?.exportPDFDialog() }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
                Button(dialog(L("PNG Görsel"))) { vm?.exportPNGDialog() }
                Button(dialog("Excel (XLSX)")) { vm?.exportExcelDialog() }
                Button(dialog("Excel (CSV)")) { vm?.exportCSVDialog() }
                Button(dialog("MS Project (XML)")) { vm?.exportMSPDIXMLDialog() }
            }
            .disabled(!state.hasProject)
            Menu(L("Maliyetsiz Müşteri Çıktısı")) {
                CustomerExportButtons { ProjectWindows.keyViewModel }
                Divider()
                Button(L("Firma ve Müşteri Bilgileri…")) { vm?.customerInfoOpen = true }
            }
            .disabled(!state.hasProject)
        }
    }

    private var backupCommands: some Commands {
        CommandGroup(after: .importExport) {
            Divider()
            Button(dialog(L("Tam Yedek Al"))) { BackupWindow.showBackup() }
            Button(dialog(L("Yedekten Geri Yükle"))) { BackupWindow.showRestore() }
        }
    }

    // MARK: Edit

    @CommandsBuilder
    private var editCommands: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button(L("Geri Al")) { TypingMonitor.shared.undo() }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!state.canUndo)
            Button(L("Yinele")) { TypingMonitor.shared.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!state.canRedo)
        }
        // macOS adds cut, copy, paste, delete and select all; the task table answers them
        CommandGroup(after: .pasteboard) {
            Button(L("Görevi Çoğalt")) { vm?.duplicateSelectedTask() }
                .keyboardShortcut("d", modifiers: .command)
                .disabled(!state.hasSelection)
        }
    }

    // MARK: View

    private var viewCommands: some Commands {
        CommandGroup(before: .toolbar) {
            Group {
                viewToggle(.gantt, "1")
                viewToggle(.trackingGantt, "2")
                viewToggle(.resourceSheet, "3")
                Toggle(RibbonTab.dashboard.title, isOn: Binding(get: { state.showsDashboard }, set: { _ in vm?.selectedRibbonTab = .dashboard }))
                    .keyboardShortcut("4", modifiers: .command)
                Divider()
                Menu(L("Zaman Ölçeği (Zoom)")) {
                    ForEach(GanttZoomLevel.allCases) { level in
                        Toggle(level.title, isOn: Binding(get: { state.zoom == level }, set: { _ in vm?.zoomLevel = level }))
                    }
                }
                Button(L("Zaman Ölçeğini Yakınlaştır")) { stepZoom(-1) }
                    // Otherwise macOS moves it to another key on some keyboards, on a Turkish one to ⌘.
                    .keyboardShortcut(KeyboardShortcut(state.zoomInKey, modifiers: .command, localization: .custom))
                    .disabled(state.zoom == GanttZoomLevel.allCases.first)
                Button(L("Zaman Ölçeğini Uzaklaştır")) { stepZoom(1) }
                    .keyboardShortcut("-", modifiers: .command)
                    .disabled(state.zoom == GanttZoomLevel.allCases.last)
                Menu(L("Filtre")) {
                    ForEach(TaskFilterMode.allCases) { filter in
                        Toggle(filter.title, isOn: Binding(get: { state.filter == filter }, set: { _ in vm?.filterMode = filter }))
                    }
                }
                Menu(L("Gantt Biçimi")) {
                    flag(L("Kritik Yol"), state.showsCriticalPath, \.highlightCriticalPath)
                    flag(L("Bolluk (Slack)"), state.showsSlack, \.showSlackBars)
                    flag(L("Baseline Çubuğu"), state.showsBaseline, \.showBaselineBars)
                    flag(L("WBS Kodları"), state.showsWBSCodes, \.showWBSCodes)
                    flag(L("Bugün Çizgisi"), state.showsToday, \.showTodayLine)
                }
            }
            .disabled(!state.hasProject)
            Divider()
            Group {
                Button(L("Tümünü Daralt")) { vm?.setAllCollapsed(true) }
                Button(L("Tümünü Genişlet")) { vm?.setAllCollapsed(false) }
            }
            .disabled(state.isEmpty)
            Divider()
            flag(L("Detay Paneli"), state.showsInspector, \.inspectorOpen)
                .keyboardShortcut("i", modifiers: .command)
                .disabled(!state.hasProject || state.showsDashboard)
            Button(state.isRibbonCollapsed ? L("Şeridi Genişlet") : L("Şeridi Daralt")) { vm?.isRibbonCollapsed.toggle() }
                .keyboardShortcut("t", modifiers: [.command, .option])
                .disabled(!state.hasProject)
            Divider()
        }
    }

    private func viewToggle(_ view: ActiveWorkspaceView, _ key: KeyEquivalent) -> some View {
        Toggle(view.title, isOn: Binding(
            get: { !state.showsDashboard && state.view == view },
            set: { _ in vm?.activeView = view }
        ))
        .keyboardShortcut(key, modifiers: .command)
    }

    private func flag(_ title: String, _ isOn: Bool, _ path: ReferenceWritableKeyPath<ProjectViewModel, Bool>) -> some View {
        Toggle(title, isOn: Binding(get: { isOn }, set: { vm?[keyPath: path] = $0 }))
    }

    private func stepZoom(_ step: Int) {
        let levels = GanttZoomLevel.allCases
        guard let vm, let index = levels.firstIndex(of: vm.zoomLevel), levels.indices.contains(index + step) else { return }
        vm.zoomLevel = levels[index + step]
    }

    // MARK: Project

    private var projectCommands: some Commands {
        CommandMenu(L("Proje")) {
            Group {
                Button(L("Görev Ekle")) { vm?.addTask(type: .task) }
                    .keyboardShortcut("n", modifiers: [.command, .option])
                Button(L("Kilometre Taşı Ekle")) { vm?.addTask(type: .milestone) }
                Button(L("Özet Görev Ekle")) { vm?.addTask(type: .summary) }
            }
            .disabled(!state.hasProject)
            Divider()
            Group {
                Button(L("Yukarı Taşı")) { vm?.moveSelectedTask(up: true) }
                    .keyboardShortcut(.upArrow, modifiers: [.command, .control])
                    .disabled(!state.canMoveUp)
                Button(L("Aşağı Taşı")) { vm?.moveSelectedTask(up: false) }
                    .keyboardShortcut(.downArrow, modifiers: [.command, .control])
                    .disabled(!state.canMoveDown)
                Button(L("Girintile")) { vm?.indentSelectedTask() }
                    .keyboardShortcut("]", modifiers: .command)
                    .disabled(!state.hasSelection)
                Button(L("Çıkıntıla")) { vm?.outdentSelectedTask() }
                    .keyboardShortcut("[", modifiers: .command)
                    .disabled(!state.canOutdent)
            }
            Divider()
            Group {
                Button(L("Üstteki Görevle Bağla")) { vm?.linkWithPreviousTask() }
                    .keyboardShortcut("l", modifiers: .command)
                    .disabled(!state.canLink)
                Button(L("Bağı Kaldır")) { vm?.unlinkSelectedTask() }
                    .keyboardShortcut("l", modifiers: [.command, .shift])
                    .disabled(!state.canUnlink)
                Menu(L("İlerleme")) {
                    ForEach([0, 25, 50, 75, 100], id: \.self) { percent in
                        Button((vm?.formats ?? RegionalFormat()).percent(Double(percent))) { vm?.setPercentOfSelection(Double(percent)) }
                    }
                }
                .disabled(!state.hasSelectedWork)
                Toggle(L("Planlama: Manuel"), isOn: Binding(get: { state.isManual }, set: { _ in vm?.toggleSchedulingModeOfSelection() }))
                    .disabled(!state.hasSelection)
            }
            Divider()
            Group {
                Button(dialog(L("Çalışma Takvimi"))) { vm?.calendarSettingsOpen = true }
                Button(dialog(L("Proje Ayarları"))) { vm?.projectSettingsOpen = true }
                    .keyboardShortcut(",", modifiers: [.command, .shift])
                Button(L("Örnek Projeyi Yükle")) { vm?.loadSampleProject() }
                    .disabled(!state.isEmpty)
            }
            .disabled(!state.hasProject)
        }
    }

    // MARK: Tools

    private var toolCommands: some Commands {
        CommandMenu(L("Araçlar")) {
            Button(L("Komut Paleti")) { vm?.commandPaletteOpen.toggle() }
                .keyboardShortcut("k", modifiers: .command)
                .disabled(!state.hasProject)
            Divider()
            Button(L("Yeniden Hesapla")) { if let vm { Task { await vm.rescheduleAndPersist() } } }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(state.isEmpty)
            Button(L("Kaynakları Dengele")) { if let vm { Task { await vm.levelResources() } } }
                .disabled(!state.canLevel)
            Divider()
            Button(L("Baseline Kaydet")) { vm?.captureBaseline0() }
                .disabled(state.isEmpty)
            Button(L("Baseline Temizle")) { vm?.clearBaseline0() }
                .disabled(!state.hasBaseline)
            Divider()
            Button(dialog(L("Ülke Tatillerini Ekle"))) { vm?.holidaysOpen = true }
                .disabled(!state.hasProject)
        }
    }

    // MARK: Help

    /// The item macOS would put here only says that there is no help.
    private var helpCommands: some Commands {
        CommandGroup(replacing: .help) {
            Button(L("ProjeMAC Yardım")) { NSWorkspace.shared.open(Self.guide) }
                .keyboardShortcut("?", modifiers: .command)
            updateButton
            Divider()
            Button(L("Hata Bildir")) { Feedback.bug.compose() }
            Button(L("Öneride Bulun")) { Feedback.suggestion.compose() }
        }
    }

    private static let guide = URL(string: "https://github.com/harunturanli/projemac#readme")!
}
