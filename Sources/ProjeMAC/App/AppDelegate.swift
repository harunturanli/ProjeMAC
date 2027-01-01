import AppKit
import ProjeMACCore
import SwiftUI

@main
struct ProjeMACApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish

    init() { AppLanguage.start() }

    var body: some Scene {
        DocumentGroup(newDocument: ProjectDocument()) { file in
            MainWorkspaceShellView(document: file.document)
                .frame(minWidth: 1024, minHeight: 680)
        }
        .defaultSize(width: 1400, height: 860)
        .commands {
            UndoCommands(language: language)
            TaskCommands(language: language)
            UpdateCommands(language: language)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        AppAppearance.saved().apply()
        TypingMonitor.shared.start()
        if let url = Bundle.main.url(forResource: "logo", withExtension: "png")
            ?? Bundle.module.url(forResource: "logo", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = img
        }
        NSApp.activate(ignoringOtherApps: true)
        AppUpdater.shared.checkAtLaunch()
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppUpdater.shared.installStagedUpdate()
    }
}
