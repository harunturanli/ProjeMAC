import ProjeMACCore
import SwiftUI

/// Sheet for the project name, start date, region and currency. Nothing changes until "Kaydet" is pressed.
struct ProjectSettingsView: View {
    @ObservedObject var vm: ProjectViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var startDate: Date
    @State private var currencyCode: String
    @State private var region: RegionalSettings
    @State private var changesWeekend = true
    @State private var choosesCountry = false

    private static var currencies: [(String, String)] { [
        ("TRY", L("Türk Lirası")), ("USD", L("ABD Doları")), ("EUR", L("Euro")), ("GBP", L("İngiliz Sterlini"))
    ] }

    init(vm: ProjectViewModel) {
        self.vm = vm
        _name = State(initialValue: vm.project.name)
        _startDate = State(initialValue: Date(timeIntervalSince1970: TimeInterval(vm.project.startDate)))
        _currencyCode = State(initialValue: vm.project.currencyCode)
        _region = State(initialValue: vm.region)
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
                regionSection
                Section {
                    Picker(L("Para Birimi"), selection: $currencyCode) {
                        ForEach(Self.currencies, id: \.0) { code, title in
                            Text("\(title) (\(code))").tag(code)
                        }
                        // Those of the chosen country and of an imported project
                        ForEach(otherCurrencies, id: \.self) { code in
                            Text(AppLanguage.current.locale.localizedString(forCurrencyCode: code).map { "\($0) (\(code))" } ?? code).tag(code)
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
        .frame(width: 480, height: 640)
    }

    // MARK: Region

    private var formats: RegionalFormat { RegionalFormat(region) }
    private var otherCurrencies: [String] {
        Set([vm.project.currencyCode, currencyCode, formats.defaultCurrency]).subtracting(Self.currencies.map(\.0)).sorted()
    }
    /// Nil when the free days stay as they are
    private var newWeek: WorkingWeek? {
        guard region.country != vm.region.country, let week = vm.activeCalendar?.workingWeek else { return nil }
        let adapted = vm.week(week, for: region)
        return adapted == week ? nil : adapted
    }

    private var regionSection: some View {
        Section {
            LabeledContent(L("Ülke")) {
                Button(region.country.map { CountryProfile.name($0) } ?? L("Uygulama diline göre")) { choosesCountry = true }
                    .popover(isPresented: $choosesCountry, arrowEdge: .trailing) {
                        CountryList(
                            codes: Self.countries, noneTitle: L("Uygulama diline göre"),
                            selection: Binding(get: { region.country }, set: chooseCountry)
                        ) { choosesCountry = false }
                        .padding(12)
                        .frame(width: 280, height: 360)
                    }
            }
            choice(L("Tarih Biçimi"), \.datePattern, RegionalFormat.datePatterns) { example($0, \.datePattern).date(Self.exampleTime) }
            choice(L("Saat Biçimi"), \.usesTwelveHours, [false, true]) { example($0, \.usesTwelveHours).time(14 * 60 + 30) }
            choice(L("Ondalık Ayracı"), \.decimalSeparator, RegionalFormat.decimalSeparators) { example($0, \.decimalSeparator).number(0.5) }
            choice(L("Binlik Ayracı"), \.groupingSeparator, RegionalFormat.groupingSeparators.filter { $0 != formats.decimalSeparator }) {
                example($0, \.groupingSeparator).number(1_234_567)
            }
            .onChange(of: formats.decimalSeparator) { _, decimal in
                // Both the same would be unreadable
                if region.groupingSeparator == decimal { region.groupingSeparator = nil }
            }
            choice(L("Haftanın İlk Günü"), \.firstWeekday, [2, 7, 1]) { DayDraft.names[example($0, \.firstWeekday).weekdays[0]] }
            if newWeek != nil {
                Toggle(L("Çalışma takviminin hafta sonunu da değiştir; görevler yeniden planlanır"), isOn: $changesWeekend)
            }
        } header: {
            Text(L("Bölgesel Biçimler"))
        } footer: {
            VStack(alignment: .leading, spacing: 3) {
                RegionSummary(formats: formats, currencyCode: currencyCode)
                Text(L("Bu projenin ekranlarında ve çıktılarında kullanılır; uygulama dilini değiştirmez. Kendi seçtiğiniz biçimler ülke değişince korunur."))
            }
            .footnoteStyle()
        }
    }

    private static let exampleTime: Int64 = 1_830_263_400
    private static let countries = Locale.Region.isoRegions.filter { $0.isISORegion && $0.subRegions.isEmpty && $0.identifier.count == 2 }.map(\.identifier)

    private func example<T>(_ value: T?, _ path: WritableKeyPath<RegionalSettings, T?>) -> RegionalFormat {
        var copy = region
        copy[keyPath: path] = value
        return RegionalFormat(copy)
    }

    /// The first row leaves the choice to the country, or to the language without one.
    private func choice<T: Hashable>(
        _ title: String, _ path: WritableKeyPath<RegionalSettings, T?>, _ values: [T], text: @escaping (T?) -> String
    ) -> some View {
        Picker(title, selection: $region[dynamicMember: path]) {
            Text(L("Otomatik (\(text(nil)))")).tag(T?.none)
            ForEach(values, id: \.self) { Text(text($0)).tag(T?.some($0)) }
        }
    }

    private func chooseCountry(_ country: String?) {
        var new = region
        new.country = country
        // Only a currency nobody has chosen in this sheet follows
        if currencyCode == vm.currency(for: region) { currencyCode = vm.currency(for: new) }
        region = new
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        vm.updateProjectSettings(name: trimmedName, startDate: startEpoch, currencyCode: currencyCode, region: region, week: changesWeekend ? newWeek : nil)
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
