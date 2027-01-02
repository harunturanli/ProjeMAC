import ProjeMACCore
import SwiftUI

/// Shows the holidays of a country and adds the chosen ones. Days that already have an entry stay as they are.
struct HolidayPicker: View {
    @ObservedObject var vm: ProjectViewModel
    let existing: [CalendarException]
    /// The days to add and the region, when that changes as well
    let onAdd: ([CalendarException], RegionalSettings?) -> Void
    private let region: RegionalSettings

    @Environment(\.dismiss) private var dismiss
    @State private var catalog: HolidayCatalog?
    @State private var country: String?
    @State private var firstYear: Int
    @State private var lastYear: Int
    @State private var excluded = Set<String>()
    @State private var appliesRegion: Bool
    @State private var isUpdating = false
    @State private var message: String?

    private struct Row: Identifiable {
        let holiday: HolidayCatalog.Holiday
        let missing: [CalendarException]
        var id: String { holiday.id }
    }

    init(
        vm: ProjectViewModel, existing: [CalendarException], region: RegionalSettings? = nil,
        onAdd: @escaping ([CalendarException], RegionalSettings?) -> Void
    ) {
        self.vm = vm
        self.existing = existing
        self.onAdd = onAdd
        let region = region ?? vm.region
        self.region = region
        _country = State(initialValue: region.country ?? "TR")
        let start = DateText.year(of: vm.project.startDate)
        _firstYear = State(initialValue: start)
        _lastYear = State(initialValue: max(start, DateText.year(of: vm.project.finishDate ?? vm.project.startDate)))
        // Somebody who has chosen a region has said how the project should look
        _appliesRegion = State(initialValue: region.country == nil)
    }

    private var code: String { country ?? "TR" }
    private var newRegion: RegionalSettings {
        var new = region
        new.country = code
        return new
    }

    private func rows(_ catalog: HolidayCatalog) -> [Row] {
        guard firstYear <= lastYear else { return [] }
        return catalog.holidays(in: code, years: firstYear...lastYear).map { holiday in
            Row(holiday: holiday, missing: HolidayCatalog.missing(holiday, in: existing, calendarId: vm.activeCalendar?.id ?? ""))
        }
    }

    var body: some View {
        let rows = catalog.map(rows) ?? []
        let chosen = rows.filter { !$0.missing.isEmpty && !excluded.contains($0.id) }
        VStack(spacing: 0) {
            HStack {
                Text(L("Ülke Tatillerini Ekle")).font(.headline)
                Spacer()
                if let catalog {
                    Text(L("Veri tarihi: \(dataDate(catalog))")).font(.caption).foregroundStyle(.secondary)
                    Button(L("Verileri Güncelle"), action: update)
                        .disabled(isUpdating)
                        .tip(L("Verileri Güncelle"), L("Yeni tatil verisi olup olmadığına internetten bakar. Seçtiğiniz ülke gönderilmez."))
                }
            }
            .padding(20)
            HStack(alignment: .top, spacing: 16) {
                CountryList(codes: catalog == nil ? [] : ProjectSettingsView.countries, selection: $country).frame(width: 220)
                VStack(alignment: .leading, spacing: 10) {
                    yearPickers
                    list(rows)
                    HStack {
                        Button(L("Tümünü Seç")) { excluded = [] }
                        Button(L("Hiçbirini Seçme")) { excluded = Set(rows.map(\.id)) }
                        Spacer()
                        if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
                    }
                    notes
                    regionChoice
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
            Divider()
            HStack {
                Spacer()
                Button(L("Vazgeç"), role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(chosen.isEmpty ? L("Uygula") : L("\(chosen.count) Tatili Ekle")) {
                    onAdd(
                        HolidayCatalog.missing(chosen.map(\.holiday), in: existing, calendarId: vm.activeCalendar?.id ?? ""),
                        changesRegion ? newRegion : nil
                    )
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(chosen.isEmpty && !changesRegion)
            }
            .padding(14)
        }
        .frame(width: 780, height: 600)
        .onChange(of: country) {
            excluded = []
            message = nil
        }
        .task {
            do { show(try await HolidayStore.load()) } catch { message = UserMessage.text(for: error) }
        }
    }

    private var changesRegion: Bool { appliesRegion && newRegion != region }

    private func show(_ new: HolidayCatalog) {
        catalog = new
        firstYear = min(max(firstYear, new.years.lowerBound), new.years.upperBound)
        lastYear = min(max(lastYear, firstYear), new.years.upperBound)
    }

    private func dataDate(_ catalog: HolidayCatalog) -> String {
        vm.formats.parseDate(catalog.generated, defaultYear: 2027).map(vm.formats.date) ?? catalog.generated
    }

    private func update() {
        isUpdating = true
        message = nil
        Task {
            do {
                let isNew = try await HolidayStore.update()
                show(try HolidayStore.catalog())
                message = isNew ? L("Tatil verileri güncellendi.") : L("Tatil verileri zaten güncel.")
            } catch {
                message = L("Güncellenemedi; kayıtlı veriler kullanılıyor. \(UserMessage.text(for: error))")
            }
            isUpdating = false
        }
    }

    // MARK: Parts

    private var yearPickers: some View {
        HStack {
            let years = catalog?.years ?? firstYear...max(firstYear, lastYear)
            Picker(L("İlk Yıl"), selection: $firstYear) { ForEach(Array(years), id: \.self) { Text(String($0)).tag($0) } }.fixedSize()
            Picker(L("Son Yıl"), selection: $lastYear) { ForEach(Array(years), id: \.self) { Text(String($0)).tag($0) } }.fixedSize()
        }
        .onChange(of: firstYear) { if lastYear < firstYear { lastYear = firstYear } }
        .onChange(of: lastYear) { if firstYear > lastYear { firstYear = lastYear } }
    }

    private func list(_ rows: [Row]) -> some View {
        List(rows) { row in
            let holiday = row.holiday
            Toggle(isOn: Binding(
                get: { !row.missing.isEmpty && !excluded.contains(row.id) },
                set: { if $0 { excluded.remove(row.id) } else { excluded.insert(row.id) } }
            )) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(holiday.name)
                        if let native = holiday.nativeName, native != holiday.name {
                            Text(native).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(dates(holiday)).monospacedDigit()
                        Text(row.missing.isEmpty ? L("Takvimde var") : kind(holiday)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .disabled(row.missing.isEmpty)
        }
        .overlay {
            if catalog == nil, message == nil { ProgressView() } else if rows.isEmpty {
                Text(catalog.map(emptyText) ?? L("Bu yıllar için tatil bulunamadı."))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
            }
        }
    }

    private func emptyText(_ catalog: HolidayCatalog) -> String {
        if !catalog.countries.contains(code) { return L("Bu ülke için tatil verisi yok. Tatilleri çalışma takvimine kendiniz ekleyin.") }
        if code == "UA", catalog.hasNoDaysOff(in: code) {
            return L("Ukrayna'da sıkıyönetim süresince resmi tatiller iş günü sayılıyor; bu yüzden eklenecek tatil yok. İş yeriniz tatil yapıyorsa o günleri çalışma takvimine kendiniz ekleyin.")
        }
        return L("Bu yıllar için tatil bulunamadı.")
    }

    private func dates(_ holiday: HolidayCatalog.Holiday) -> String {
        let first = vm.formats.date(holiday.firstDay)
        return holiday.firstDay == holiday.lastDay ? first : "\(first) – \(vm.formats.date(holiday.lastDay))"
    }

    private func kind(_ holiday: HolidayCatalog.Holiday) -> String {
        if holiday.isWorkingDay { return L("Çalışma Günü") }
        return holiday.workUntil.map { L("Yarım gün (\(vm.formats.time($0))'e kadar)") } ?? L("Tatil")
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 3) {
            let missing = firstYear <= lastYear ? catalog?.unconfirmedYears(in: code, years: firstYear...lastYear) ?? [] : []
            if !missing.isEmpty {
                Label(
                    L("Tarihi kesinleşmemiş tatiller listede yok: \(missing.map(String.init).joined(separator: ", ")). Resmi duyurudan sonra kendiniz ekleyin."),
                    systemImage: "exclamationmark.triangle"
                )
            }
            Text(L("Yalnızca ülke genelindeki tatiller gösterilir; eyalet ve bölge tatillerini kendiniz ekleyin. Kaynak: açık kaynaklı “holidays” verisi (MIT)."))
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var regionChoice: some View {
        VStack(alignment: .leading, spacing: 3) {
            Toggle(L("Projenin biçimlerini ve hafta sonunu da bu ülkeye göre ayarla"), isOn: $appliesRegion)
            if appliesRegion {
                RegionSummary(formats: RegionalFormat(newRegion), currencyCode: vm.currency(for: newRegion)).padding(.leading, 20)
            }
        }
    }
}

/// Examples of a region in one line, and its free days.
struct RegionSummary: View {
    let formats: RegionalFormat
    let currencyCode: String

    private var weekend: String {
        formats.weekdays.filter(formats.weekend.contains).map { DayDraft.names[$0] }.joined(separator: ", ")
    }

    var body: some View {
        // 31 December 2027, 14:30
        Text(
            "\(formats.dateTime(1_830_263_400)) · \(formats.number(1_234_567.89)) · \(formats.money(35_000, currencyCode: currencyCode)) · "
                + L("Hafta sonu: \(weekend)")
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}
