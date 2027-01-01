import AppKit
import ProjeMACCore
import SwiftUI

/// Asks a new user for the language, before the first project window. (The macOS installer has no reliable step for
/// this, and here everyone who uses the Mac chooses for themselves.)
struct FirstLaunchView: View {
    let icon: NSImage?
    let done: (AppLanguage) -> Void
    @State private var language = AppLanguage.turkish

    var body: some View {
        VStack(spacing: 14) {
            if let icon {
                Image(nsImage: icon).resizable().scaledToFit().frame(width: 72, height: 72).accessibilityHidden(true)
            }
            Text(inSelected { L("ProjeMAC'e hoş geldiniz") }).font(.title2.weight(.semibold))
            Text(inSelected { L("Uygulamanın dilini seçin. Sonra üst şeritteki küre düğmesinden değiştirebilirsiniz.") })
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(height: 50, alignment: .top)
            Picker("", selection: $language) {
                ForEach(AppLanguage.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
            Button(inSelected { L("Devam") }) { done(language) }
                .keyboardShortcut(.defaultAction)
                .controlSize(.large)
        }
        .padding(28)
        .frame(width: 360)
    }

    /// The window speaks the language that is selected at the moment.
    private func inSelected(_ text: () -> String) -> String {
        AppLanguage.$override.withValue(language, operation: text)
    }

    /// Returns after the choice. Quitting instead leaves it open, and the next start asks again.
    @MainActor
    static func ask(icon: NSImage?) -> AppLanguage {
        var chosen = AppLanguage.turkish
        let view = FirstLaunchView(icon: icon) {
            chosen = $0
            NSApp.stopModal()
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.styleMask = [.titled]
        window.title = "ProjeMAC"
        window.isReleasedWhenClosed = false
        // Otherwise logging out or shutting down waits for an answer
        window.preventsApplicationTerminationWhenModal = false
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        NSApp.runModal(for: window)
        window.close()
        return chosen
    }
}
