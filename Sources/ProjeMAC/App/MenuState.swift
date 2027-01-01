import AppKit
import Carbon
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
    var zoomInKey: KeyEquivalent = "+"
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
    private var isTranslating = false
    private var isWaiting = false

    private override init() {
        super.init()
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification, NSWindow.willCloseNotification,
                     NSText.didChangeNotification, NSText.didEndEditingNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(somethingChanged(_:)), name: name, object: nil)
        }
        for name in [NSMenu.didAddItemNotification, NSMenu.didChangeItemNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(menuChanged(_:)), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(somethingChanged(_:)), name: NSTextInputContext.keyboardSelectionDidChangeNotification, object: nil
        )
    }

    /// Opening a menu lets SwiftUI and macOS fill it again, with the titles of the language the app was started in.
    @objc private func menuChanged(_ note: Notification) {
        guard !isTranslating, let menu = note.object as? NSMenu, let main = NSApp.mainMenu,
              menu.supermenu === main || menu.supermenu?.supermenu === main else { return }
        isTranslating = true
        // Also runs while a menu is open
        RunLoop.main.perform(inModes: [.common, .eventTracking]) { [weak self] in
            MainActor.assumeIsolated {
                SystemMenus.translate()
                self?.isTranslating = false
            }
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
        if KeyboardLayout.typesPlusWithScreenshotKeys { new.zoomInKey = "=" }
        if new != now { now = new }
        SystemMenus.translate()
    }
}

/// The keyboard the user types on.
@MainActor
enum KeyboardLayout {
    /// On a Turkish keyboard "+" is Shift and 4, and with the command key that is the shortcut of macOS for a picture of
    /// the screen. Shift with 3, 4 and 5 is taken on every Mac.
    static var typesPlusWithScreenshotKeys: Bool {
        TISCopyCurrentKeyboardLayoutInputSource().map { typesPlusWithScreenshotKeys($0.takeRetainedValue()) } ?? false
    }

    static func typesPlusWithScreenshotKeys(_ source: TISInputSource) -> Bool {
        [kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5].contains { text(UInt16($0), shift: true, in: source) == "+" }
    }

    private static func text(_ key: UInt16, shift: Bool, in source: TISInputSource) -> String? {
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes -> String? in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            var deadKeys: UInt32 = 0
            var length = 0
            var characters = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(
                layout, key, UInt16(kUCKeyActionDown), shift ? UInt32(shiftKey >> 8) : 0, UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length, &characters
            )
            return status == noErr ? String(utf16CodeUnits: characters, count: length) : nil
        }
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

    /// Items whose action does not tell what they are
    private static let itemTitles: [(names: Set<String>, title: () -> String)] = [
        (["Ayarlar…", "Settings…", "Preferences…", "Einstellungen …", "Einstellungen…", "Réglages…"], { L("Ayarlar…") }),
        (["Geri Dön", "Revert To", "Zurücksetzen auf", "Revenir à"], { L("Geri Dön") })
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
        case "closeAll:": return L("Tümünü Kapat")
        case "saveDocument:": return L("Kaydet")
        case "saveDocumentAs:": return L("Farklı Kaydet…")
        case "duplicateDocument:": return L("Çoğalt")
        case "revertDocumentToSaved:": return L("Kaydedilene Dön")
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

    static func translate(_ menu: NSMenu? = NSApp.mainMenu) {
        guard let main = menu else { return }
        for item in main.items {
            guard let menu = item.submenu else { continue }
            if let title = menuTitles.first(where: { $0.names.contains(menu.title) })?.title(), menu.title != title {
                menu.title = title
                item.title = title
            }
            for (previous, entry) in zip([nil] + menu.items, menu.items) {
                if let submenu = entry.submenu,
                   let clear = submenu.items.first(where: { $0.action == #selector(NSDocumentController.clearRecentDocuments(_:)) }) {
                    let title = L("Son Kullanılanı Aç")
                    if entry.title != title { entry.title = title }
                    if submenu.title != title { submenu.title = title }
                    if clear.title != L("Menüyü Temizle") { clear.title = L("Menüyü Temizle") }
                }
                if let title = itemTitles.first(where: { $0.names.contains(entry.title) })?.title() {
                    if entry.title != title { entry.title = title }
                    continue
                }
                // The option key turns some items into another command with the same action
                guard !entry.isAlternate || entry.action != previous?.action, let action = entry.action, let title = itemTitle(NSStringFromSelector(action)),
                      entry.title != title else { continue }
                entry.title = title
            }
        }
    }
}
