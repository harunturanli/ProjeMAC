import AppKit
import CoreServices
import ProjeMACCore

/// Keeps the app running in the menu bar. Closing the last project window only hides it, so that the project comes back
/// with its selection, undo steps and unsaved changes. Nothing runs while the window is hidden.
@MainActor
final class AppLifecycle: NSObject, NSMenuDelegate, NSMenuItemValidation {
    static let shared = AppLifecycle()

    /// What the red button did before it was taken over
    private final class CloseAction {
        weak var target: AnyObject?
        let action: Selector?

        init(_ button: NSButton) {
            target = button.target
            action = button.action
        }
    }

    private var statusItem: NSStatusItem?
    private var keyMonitor: Any?
    private let hidden = NSHashTable<NSWindow>.weakObjects()
    private let fullScreen = NSHashTable<NSWindow>.weakObjects()
    private weak var leavingFullScreen: NSWindow?
    private let closeActions = NSMapTable<NSButton, CloseAction>.weakToStrongObjects()

    func start(icon: NSImage?) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = (icon ?? NSApp.applicationIconImage)?.copy() as? NSImage
        image?.size = NSSize(width: 18, height: 18)
        item.button?.image = image
        item.button?.setAccessibilityLabel("ProjeMAC")
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command,
                  event.charactersIgnoringModifiers?.lowercased() == "w" else { return event }
            let isHandled = MainActor.assumeIsolated {
                NSApp.keyWindow.map { AppLifecycle.shared.hideIfLast($0) } ?? false
            }
            return isHandled ? nil : event
        }
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(menuWillTrack(_:)), name: NSMenu.didBeginTrackingNotification, object: nil)
        center.addObserver(self, selector: #selector(didExitFullScreen(_:)), name: NSWindow.didExitFullScreenNotification, object: nil)
    }

    // MARK: Menu bar

    /// Built each time it opens, in the language chosen by then.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: L("Aç"), action: #selector(open(_:)), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: L("Çık"), action: #selector(quit(_:)), keyEquivalent: "").target = self
    }

    @objc private func open(_ sender: Any?) {
        if !restore() && !hasOpenWindow {
            NSDocumentController.shared.newDocument(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    // MARK: Closing

    /// Takes over the red button of a project window.
    func adopt(_ window: NSWindow) {
        guard let button = window.standardWindowButton(.closeButton), button.target !== self else { return }
        closeActions.setObject(CloseAction(button), forKey: button)
        button.target = self
        button.action = #selector(closeButtonPressed(_:))
    }

    @objc private func closeButtonPressed(_ sender: NSButton) {
        guard let window = sender.window, !hideIfLast(window) else { return }
        if let original = closeActions.object(forKey: sender), let action = original.action {
            NSApp.sendAction(action, to: original.target ?? window, from: sender)
        } else {
            window.performClose(sender)
        }
    }

    /// File > Close sends `performClose:` straight to the window, so the item is taken over when the menu opens.
    @objc private func menuWillTrack(_ note: Notification) {
        guard let menu = note.object as? NSMenu, menu === NSApp.mainMenu else { return }
        for item in menu.items.compactMap(\.submenu).flatMap(\.items) where item.action == #selector(NSWindow.performClose(_:)) {
            item.target = self
            item.action = #selector(closeFromMenu(_:))
        }
        SystemMenus.translate()
    }

    @objc private func closeFromMenu(_ sender: Any?) {
        guard let window = NSApp.keyWindow, !hideIfLast(window) else { return }
        window.performClose(sender)
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        item.action != #selector(closeFromMenu(_:)) || NSApp.keyWindow?.styleMask.contains(.closable) == true
    }

    /// Hides the only open project window instead of closing it. With others open the project closes as usual,
    /// so that memory holds no more than what the user left open.
    private func hideIfLast(_ window: NSWindow) -> Bool {
        if window === leavingFullScreen { return true }
        let projects = ProjectWindows.all
        guard let vm = projects.first(where: { $0.window === window })?.vm,
              window.attachedSheet == nil, (window.tabbedWindows?.count ?? 1) < 2,
              !projects.contains(where: { $0.window !== window && isOpen($0.window) }) else { return false }
        TipController.shared.hide()
        // Takes over what is being typed, then writes it to the file (or the draft of an unnamed project)
        vm.pendingText.finish()
        if window.firstResponder is NSTextView { window.makeFirstResponder(nil) }
        vm.saveNow()
        if let document = window.windowController?.document as? NSDocument, document.hasUnautosavedChanges {
            let name = document.displayName ?? vm.project.name
            document.autosave(withImplicitCancellability: false) { error in
                guard let error else { return }
                let reason = UserMessage.text(for: error)
                MainActor.assumeIsolated {
                    AppLifecycle.shared.restore()
                    let alert = NSAlert()
                    alert.messageText = L("“\(name)” kaydedilemedi")
                    alert.informativeText = reason
                    alert.addButton(withTitle: L("Tamam"))
                    alert.runModal()
                }
            }
        }
        hidden.add(window)
        if window.styleMask.contains(.fullScreen) {
            // Hidden at once, it would leave an empty space behind
            fullScreen.add(window)
            leavingFullScreen = window
            window.toggleFullScreen(nil)
        } else {
            window.orderOut(nil)
        }
        return true
    }

    @objc private func didExitFullScreen(_ note: Notification) {
        guard let window = note.object as? NSWindow, window === leavingFullScreen else { return }
        leavingFullScreen = nil
        window.orderOut(nil)
    }

    // MARK: Coming back

    private func isOpen(_ window: NSWindow) -> Bool { window.isVisible || window.isMiniaturized }

    private var hasOpenWindow: Bool { ProjectWindows.all.contains { isOpen($0.window) } }

    /// Shows the hidden windows as they were left. False when there is none.
    @discardableResult
    func restore() -> Bool {
        // One that was opened again from Finder is already on screen
        hidden.allObjects.filter { $0 !== leavingFullScreen && isOpen($0) }.forEach(hidden.remove)
        let windows = hidden.allObjects.filter { $0 !== leavingFullScreen }
        for window in windows {
            hidden.remove(window)
            window.makeKeyAndOrderFront(nil)
            if fullScreen.contains(window) {
                fullScreen.remove(window)
                window.toggleFullScreen(nil)
            }
        }
        return !windows.isEmpty
    }

    /// Before quitting: a project that still has to be saved asks in its own window.
    func showUnsaved() {
        let isUnsaved = hidden.allObjects.contains { ($0.windowController?.document as? NSDocument)?.isDocumentEdited == true }
        if isUnsaved, restore() { NSApp.activate(ignoringOtherApps: true) }
    }
}

/// Hands over to the copy of the app that is already running. macOS itself only prevents a second start of the same file,
/// not of a copy in another folder or from the disk image.
@MainActor
final class SingleInstance: NSObject {
    private static var handover: SingleInstance?
    private let running: NSRunningApplication

    private init(_ running: NSRunningApplication) { self.running = running }

    /// Called before the first window. True when this copy is about to quit.
    static func yieldToRunningCopy() -> Bool {
        guard let id = Bundle.main.bundleIdentifier else { return false }
        let me = NSRunningApplication.current
        // Of two copies started together only the later one gives way
        guard let other = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: {
            $0 != me && !$0.isTerminated && startsBefore($0, me)
        }) else { return false }
        let handover = SingleInstance(other)
        self.handover = handover
        NSApp.setActivationPolicy(.accessory)
        for event in [kAEOpenApplication, kAEOpenDocuments] {
            NSAppleEventManager.shared().setEventHandler(
                handover, andSelector: #selector(received(_:reply:)),
                forEventClass: AEEventClass(kCoreEventClass), andEventID: AEEventID(event)
            )
        }
        // When started without any event
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { handover.finish(files: nil) } }
        return true
    }

    private static func startsBefore(_ a: NSRunningApplication, _ b: NSRunningApplication) -> Bool {
        if let first = a.launchDate, let second = b.launchDate, first != second { return first < second }
        return a.processIdentifier < b.processIdentifier
    }

    @objc private func received(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        finish(files: event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject)))
    }

    /// Passes on the files this copy was asked to open; without any, the running copy shows its windows.
    private func finish(files: NSAppleEventDescriptor?) {
        let event = NSAppleEventDescriptor.appleEvent(
            withEventClass: AEEventClass(kCoreEventClass),
            eventID: AEEventID(files == nil ? kAEReopenApplication : kAEOpenDocuments),
            targetDescriptor: NSAppleEventDescriptor(processIdentifier: running.processIdentifier),
            returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID)
        )
        if let files { event.setParam(files, forKeyword: AEKeyword(keyDirectObject)) }
        _ = try? event.sendEvent(options: [.noReply], timeout: 5)
        NSApp.yieldActivation(to: running)
        running.activate()
        exit(0)
    }
}
