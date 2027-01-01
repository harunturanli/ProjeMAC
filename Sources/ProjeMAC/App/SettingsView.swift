import ProjeMACCore
import SwiftUI

/// ProjeMAC > Settings: what belongs to the user and not to a project.
struct SettingsView: View {
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .system
    @AppStorage(AppUpdater.automaticKey) private var automatic = true

    var body: some View {
        Form {
            Picker(L("Dil"), selection: Binding(get: { language }, set: { AppLanguage.choose($0) })) {
                ForEach(AppLanguage.allCases) { Text($0.name).tag($0) }
            }
            Picker(L("Görünüm Modu"), selection: $appearance) {
                ForEach(AppAppearance.allCases) { Text($0.title).tag($0) }
            }
            .onChange(of: appearance) { _, mode in mode.apply() }
            Toggle(L("Güncellemeleri Otomatik Denetle"), isOn: $automatic)
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .id(language)
        .environment(\.locale, language.locale)
    }
}
