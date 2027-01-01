import ProjeMACCore
import SwiftUI

/// Sheet for the project name, start date and currency. Nothing changes until "Kaydet" is pressed.
struct ProjectSettingsView: View {
    @ObservedObject var vm: ProjectViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var startDate: Date
    @State private var currencyCode: String

    private static var currencies: [(String, String)] { [
        ("TRY", L("Türk Lirası")), ("USD", L("ABD Doları")), ("EUR", L("Euro")), ("GBP", L("İngiliz Sterlini"))
    ] }

    init(vm: ProjectViewModel) {
        self.vm = vm
        _name = State(initialValue: vm.project.name)
        _startDate = State(initialValue: Date(timeIntervalSince1970: TimeInterval(vm.project.startDate)))
        _currencyCode = State(initialValue: vm.project.currencyCode)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var startEpoch: Int64 { Int64(startDate.timeIntervalSince1970) }

    /// Set when the chosen day is a weekend or holiday, so tasks begin later than the chosen date.
    private var firstWorkingDay: String? {
        let first = vm.activeCalendarCalculator.nextWorkingStart(from: startEpoch)
        guard first / 86_400 != startEpoch / 86_400 else { return nil }
        var style = Date.FormatStyle(date: .long, time: .omitted, locale: AppLanguage.current.locale)
        style.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return Date(timeIntervalSince1970: TimeInterval(first)).formatted(style)
    }

    private var hasFixedDates: Bool {
        vm.tasks.contains { $0.taskType != .summary && ($0.schedulingMode == .manual || $0.constraintDate != nil) }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(L("Proje Ayarları"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.horizontal, .top], 20)
            Form {
                Section {
                    TextField(L("Proje Adı"), text: $name)
                        .onSubmit(save)
                }
                Section {
                    DatePicker(L("Başlangıç Tarihi"), selection: $startDate, displayedComponents: [.date])
                        .environment(\.timeZone, TimeZone(secondsFromGMT: 0) ?? .current)
                } footer: {
                    VStack(alignment: .leading, spacing: 3) {
                        if let firstWorkingDay {
                            Text(L("Seçilen gün tatil; görevler \(firstWorkingDay) tarihinde başlar."))
                        }
                        if hasFixedDates {
                            Text(L("Manuel planlanan görevlerin ve tarih kısıtlarının tarihleri değişmez."))
                        }
                    }
                    .footnoteStyle()
                }
                Section {
                    Picker(L("Para Birimi"), selection: $currencyCode) {
                        ForEach(Self.currencies, id: \.0) { code, title in
                            Text("\(title) (\(code))").tag(code)
                        }
                        // An imported project can use any other currency
                        if !Self.currencies.contains(where: { $0.0 == vm.project.currencyCode }) {
                            Text(vm.project.currencyCode).tag(vm.project.currencyCode)
                        }
                    }
                } footer: {
                    if currencyCode != vm.project.currencyCode {
                        Text(L("Yalnızca birim değişir; girilmiş tutarlar kurla çevrilmez."))
                            .footnoteStyle()
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(L("Vazgeç"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Kaydet"), action: save)
                .keyboardShortcut(.defaultAction)
                .disabled(trimmedName.isEmpty)
            }
            .padding(14)
        }
        .frame(width: 440, height: 390)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        vm.updateProjectSettings(name: trimmedName, startDate: startEpoch, currencyCode: currencyCode)
        dismiss()
    }
}

private extension View {
    func footnoteStyle() -> some View {
        font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
