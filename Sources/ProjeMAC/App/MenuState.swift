import AppKit
import Combine
import ProjeMACCore
import SwiftUI

/// What the menu bar has to know about the project in the front window. A copy, so that the menus are only rebuilt when
/// one of these values changes and not with every change of the project.
struct MenuSnapshot: Equatable {
    /// False without a project window, and while a sheet or another window has the keyboard
    var hasProject = false
    var isEmpty = true
    var hasSelection = false
    var hasSelectedWork = false
    var canMoveUp = false
    var canMoveDown = false
    var canOutdent = false
    var canLink = false
    var canUnlink = false
    var canUndo = false
    var canRedo = false
    var isManual = false
    var hasBaseline = false
    var canLevel = false
    var showsDashboard = false
    var showsInspector = false
    var isRibbonCollapsed = false
    var view = ActiveWorkspaceView.gantt
    var zoom = GanttZoomLevel.day
    var filter = TaskFilterMode.all
    var showsCriticalPath = false
    var showsSlack = false
    var showsBaseline = false
    var showsWBSCodes = false
    var showsToday = false
}

extension MenuSnapshot {
    @MainActor
    init(_ vm: ProjectViewModel) {
        let selected = vm.tasks.filter { vm.selectedTaskIds.contains($0.id) }
        hasProject = true
        isEmpty = vm.tasks.isEmpty
        hasSelection = !selected.isEmpty
        hasSelectedWork = selected.contains { $0.taskType != .summary }
        canMoveUp = vm.canMoveSelectedTask(up: true)
        canMoveDown = vm.canMoveSelectedTask(up: false)
        canOutdent = selected.contains { $0.outlineLevel > 0 }
        canLink = hasSelectedWork
        canUnlink = vm.dependencies.contains { vm.selectedTaskIds.contains($0.successorId) }
        canUndo = vm.undoManager.canUndo
        canRedo = vm.undoManager.canRedo
        isManual = vm.selectedTask?.schedulingMode == .manual
        hasBaseline = !vm.baselineTasks.isEmpty
        canLevel = !vm.isLeveling && !vm.overloads.isEmpty
        showsDashboard = vm.showsDashboard
        showsInspector = vm.inspectorOpen
        isRibbonCollapsed = vm.isRibbonCollapsed
        view = vm.activeView
        zoom = vm.zoomLevel
        filter = vm.filterMode
        showsCriticalPath = vm.highlightCriticalPath
        showsSlack = vm.showSlackBars
        showsBaseline = vm.showBaselineBars
        showsWBSCodes = vm.showWBSCodes
        showsToday = vm.showTodayLine
    }
}

/// Follows the front window and the project in it.
@MainActor
final class MenuState: NSObject, ObservableObject {
    static let shared = MenuState()

    @Published private(set) var now = MenuSnapshot()
    private weak var vm: ProjectViewModel?
    private var changes: AnyCancellable?
    private var isWaiting = false

    private override init() {
        super.init()
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification, NSWindow.willCloseNotification,
                     NSText.didChangeNotification, NSText.didEndEditingNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(somethingChanged(_:)), name: name, object: nil)
        }
    }

    @objc private func somethingChanged(_ note: Notification) { refreshSoon() }

    /// Once for all changes that come together; by then the new values are in place.
    func refreshSoon() {
        guard !isWaiting else { return }
        isWaiting = true
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            isWaiting = false
            refresh()
        }
    }

    private func refresh() {
        let front = ProjectWindows.keyViewModel
        if front !== vm || changes == nil {
            vm = front
            changes = front?.objectWillChange.sink { [weak self] _ in self?.refreshSoon() }
        }
        var new = front.map { MenuSnapshot($0) } ?? MenuSnapshot()
        // A text has its own steps, also in a sheet
        if TypingMonitor.shared.isTyping {
            new.canUndo = true
            new.canRedo = true
        }
        if new != now { now = new }
        SystemMenus.translate()
    }
}

/// The menus that macOS itself fills. It reads their language when the app starts; this keeps them in the chosen one.
@MainActor
enum SystemMenus {
    private static let menuTitles: [(names: Set<String>, title: () -> String)] = [
        (["File", "Dosya", "Ablage", "Datei", "Fichier"], { L("Dosya") }),
        (["Edit", "Düzen", "Bearbeiten", "Édition", "Edition"], { L("Düzen") }),
        (["View", "Görüntü", "Görünüm", "Darstellung", "Ansicht", "Présentation", "Affichage"], { L("Görünüm") }),
        (["Window", "Pencere", "Fenster", "Fenêtre"], { L("Pencere") }),
        (["Help", "Yardım", "Hilfe", "Aide"], { L("Yardım") })
    ]

    private static func itemTitle(_ action: String) -> String? {
        switch action {
        case "orderFrontStandardAboutPanel:": return L("ProjeMAC Hakkında")
        case "showSettingsWindow:", "showPreferencesWindow:": return L("Ayarlar…")
        case "hide:": return L("ProjeMAC'i Gizle")
        case "hideOtherApplications:": return L("Diğerlerini Gizle")
        case "unhideAllApplications:": return L("Tümünü Göster")
        case "terminate:": return L("ProjeMAC'ten Çık")
        case "newDocument:": return L("Yeni")
        case "openDocument:": return L("Aç…")
        case "clearRecentDocuments:": return L("Menüyü Temizle")
        case "performClose:", "closeFromMenu:": return L("Kapat")
        case "saveDocument:": return L("Kaydet")
        case "duplicateDocument:": return L("Çoğalt")
        case "renameDocument:": return L("Yeniden Adlandır…")
        case "moveDocument:": return L("Taşı…")
        case "cut:": return L("Kes")
        case "copy:": return L("Kopyala")
        case "paste:": return L("Yapıştır")
        case "delete:": return L("Sil")
        case "selectAll:": return L("Tümünü Seç")
        case "performMiniaturize:": return L("Simge Durumuna Küçült")
        case "performZoom:": return L("Büyüt")
        case "arrangeInFront:": return L("Tümünü Öne Getir")
        default: return nil
        }
    }

    static func translate() {
        guard let main = NSApp.mainMenu else { return }
        for item in main.items {
            guard let menu = item.submenu else { continue }
            if let title = menuTitles.first(where: { $0.names.contains(menu.title) })?.title(), menu.title != title {
                menu.title = title
                item.title = title
            }
            for entry in menu.items {
                // The option key turns some items into another command with the same action
                guard !entry.isAlternate, let action = entry.action, let title = itemTitle(NSStringFromSelector(action)),
                      entry.title != title else { continue }
                entry.title = title
            }
        }
    }
}
