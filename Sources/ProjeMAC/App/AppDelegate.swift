import AppKit
import ProjeMACCore
import SwiftUI

@main
struct ProjeMACApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish
    @StateObject private var menu = MenuState.shared

    init() { AppLanguage.start() }

    var body: some Scene {
        DocumentGroup(newDocument: ProjectDocument()) { file in
            MainWorkspaceShellView(document: file.document)
                .frame(minWidth: 1024, minHeight: 680)
        }
        .defaultSize(width: 1400, height: 860)
        .commands {
            MainMenuCommands(language: language, state: menu.now)
        }
        Settings { SettingsView() }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var isSecondCopy = false

    private var logo: NSImage? {
        (Bundle.main.url(forResource: "logo", withExtension: "png") ?? Bundle.module.url(forResource: "logo", withExtension: "png"))
            .flatMap(NSImage.init(contentsOf:))
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        isSecondCopy = SingleInstance.yieldToRunningCopy()
        if !isSecondCopy { AppLanguage.chooseAtFirstLaunch(icon: logo) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !isSecondCopy else { return }
        NSApp.setActivationPolicy(.regular)
        AppAppearance.saved().apply()
        TypingMonitor.shared.start()
        if let logo { NSApp.applicationIconImage = logo }
        AppLifecycle.shared.start(icon: NSApp.applicationIconImage)
        NSApp.activate(ignoringOtherApps: true)
        AppUpdater.shared.checkAtLaunch()
        Task.detached(priority: .utility) { TemporaryFolder.removeAbandoned(in: FileManager.default.temporaryDirectory) }
    }

    /// The app goes on in the menu bar.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Dock or Finder. True lets the system open a new window when there is nothing to bring back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        hasVisibleWindows || !AppLifecycle.shared.restore()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        AppLifecycle.shared.restore()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        AppLifecycle.shared.showUnsaved()
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppUpdater.shared.installStagedUpdate()
        TemporaryFolder.removeAll()
    }
}
