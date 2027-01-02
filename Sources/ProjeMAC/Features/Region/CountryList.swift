import ProjeMACCore
import SwiftUI

/// Countries with a search field. They are found by their name in any language of the app and by their code.
struct CountryList: View {
    let codes: [String]
    /// Title of the row that stands for no country; without one there is always a country
    var noneTitle: String?
    @Binding var selection: String?
    var onChoose: () -> Void = {}
    @State private var search = ""

    private struct Entry: Identifiable {
        let id: String
        let name: String
        let keywords: String
    }

    private static func plain(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "ı", with: "i")
    }

    private var entries: [Entry] {
        let wanted = Self.plain(search.trimmingCharacters(in: .whitespaces))
        let none = noneTitle.map { [Entry(id: "", name: $0, keywords: "")] } ?? []
        return (search.isEmpty ? none : []) + codes
            .map { code in
                let names = AppLanguage.allCases.map { CountryProfile.name(code, in: $0) }
                return Entry(id: code, name: CountryProfile.name(code), keywords: Self.plain((names + [code]).joined(separator: "\n")))
            }
            .filter { wanted.isEmpty || $0.keywords.contains(wanted) }
            .sorted { $0.name.compare($1.name, locale: AppLanguage.current.locale) == .orderedAscending }
    }

    var body: some View {
        let entries = entries
        VStack(spacing: 8) {
            TextField(L("Ülke Ara"), text: $search).textFieldStyle(.roundedBorder)
            ScrollViewReader { scroll in
                // Not a List, see RowList
                Table(entries, selection: Binding<String?>(get: { selection ?? "" }, set: { if let code = $0 { choose(code) } })) {
                    TableColumn("") { Text($0.name) }
                }
                .tableColumnHeaders(.hidden)
                .alternatingRowBackgrounds(.disabled)
                .onAppear { if let selection { scroll.scrollTo(selection, anchor: .center) } }
            }
            .overlay { if entries.isEmpty { Text(L("Ülke bulunamadı.")).foregroundStyle(.secondary) } }
        }
    }

    private func choose(_ code: String) {
        let new = code.isEmpty ? nil : code
        guard new != nil || noneTitle != nil, new != selection else { return }
        selection = new
        onChoose()
    }
}
