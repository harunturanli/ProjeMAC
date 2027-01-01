import AppKit
import ProjeMACCore
import SwiftUI

extension AppLanguage {
    /// Before the first window: takes over the stored language, or chooses and stores one on the first start.
    @MainActor
    static func start() {
        let defaults = UserDefaults.standard
        let isFirstStart = defaults.string(forKey: storageKey) == nil
        current = saved(in: defaults, isExistingUser: defaults.object(forKey: AppUpdater.lastCheckKey) != nil)
        if isFirstStart { current.store() }
    }

    private func store() {
        UserDefaults.standard.set(rawValue, forKey: Self.storageKey)
        // For what macOS writes itself: File and Edit menus, open and save panels. Read when the app starts.
        UserDefaults.standard.set([rawValue], forKey: "AppleLanguages")
    }

    /// Changes the language of all open windows.
    @MainActor
    static func choose(_ language: AppLanguage) {
        guard language != current else { return }
        // The fields are built anew, so what is being typed has to be taken over first
        for (window, vm) in ProjectWindows.all {
            vm.pendingText.finish()
            if window.firstResponder is NSTextView { window.makeFirstResponder(nil) }
        }
        current = language
        language.store()
        for (_, vm) in ProjectWindows.all {
            // Writes the messages about conflicts again
            Task { await vm.rescheduleAndPersist() }
        }
    }
}

/// The language choice in the top strip, beside light and dark mode.
struct LanguageMenu: View {
    @ObservedObject var vm: ProjectViewModel
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish

    var body: some View {
        Menu {
            Picker(L("Dil"), selection: Binding(get: { language }, set: choose)) {
                ForEach(AppLanguage.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "globe")
                Text(language.rawValue.uppercased()).font(.system(size: 10, weight: .medium))
            }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .fixedSize()
        .tip(L("Dil: \(language.name)"), L("Ekranların ve çıktıların dilini değiştirir"))
        .accessibilityLabel(L("Dil: \(language.name)"))
        .padding(.horizontal, 4)
    }

    private func choose(_ new: AppLanguage) {
        guard new != language else { return }
        AppLanguage.choose(new)
        vm.showToast(L("Dil: Türkçe. Dosya ve Düzen gibi macOS menüleri, uygulama yeniden açıldığında değişir."))
    }
}
