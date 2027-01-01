import ProjeMACCore
import SwiftUI

/// Sheet for working hours and holidays. Nothing changes until "Kaydet" is pressed.
struct CalendarSettingsView: View {
    enum Page { case hours, holidays }

    @ObservedObject var vm: ProjectViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var page: Page
    @State private var days: [DayDraft]
    @State private var exceptions: [CalendarException]
    @State private var year: Int?
    @State private var selection: Set<String> = []
    @State private var edited: SpecialDayDraft?
    @State private var message: String?

    init(vm: ProjectViewModel, page: Page = .hours) {
        self.vm = vm
        _page = State(initialValue: page)
        _days = State(initialValue: (vm.activeCalendar?.workingWeek ?? .standard).days.map { DayDraft($0) })
        _exceptions = State(initialValue: vm.calendarExceptions)
        _year = State(initialValue: Self.year(of: vm.project.startDate))
    }

    private static func year(of epoch: Int64) -> Int { Int(DateText.format(epoch).suffix(4)) ?? 2000 }

    private var week: WorkingWeek {
        var week = WorkingWeek.standard
        week.days = days.map(\.intervals)
        return week
    }

    private var problem: String? {
        if let index = days.firstIndex(where: { $0.problem != nil }) {
            return "\(DayDraft.names[index]): \(days[index].problem ?? "")"
        }
        return days.contains(where: \.isWorking) ? nil : "En az bir çalışma günü seçin."
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Çalışma Takvimi").font(.headline)
                Spacer()
                Picker("Bölüm", selection: $page) {
                    Text("Çalışma Saatleri").tag(Page.hours)
                    Text("Tatiller ve Özel Günler").tag(Page.holidays)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            .padding(20)

            switch page {
            case .hours: hoursPage
            case .holidays: holidaysPage
            }

            Divider()
            HStack {
                if let problem {
                    Label(problem, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.red)
                }
                Spacer()
                Button("Vazgeç", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Kaydet") {
                    vm.updateCalendar(week: week, exceptions: exceptions)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(problem != nil)
            }
            .padding(14)
        }
        .frame(width: 740, height: 500)
        .sheet(item: $edited) { draft in
            SpecialDayEditor(draft: draft, isNew: !exceptions.contains { $0.id == draft.id }) { store($0) }
        }
    }

    // MARK: Hours

    private var hoursPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 9) {
                GridRow {
                    Text("Gün")
                    Text("Çalışma")
                    Text("Mola")
                    Text("Toplam").gridColumnAlignment(.trailing)
                    Text("")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                ForEach(days.indices, id: \.self) { i in row(i) }
            }
            Spacer(minLength: 0)
            Text(summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ i: Int) -> some View {
        GridRow {
            Toggle(DayDraft.names[i], isOn: $days[i].isWorking)
                .frame(width: 110, alignment: .leading)
            if days[i].isWorking {
                HStack(spacing: 5) {
                    TimeField("\(DayDraft.names[i]) başlangıç", minute: $days[i].start)
                    Text("–")
                    TimeField("\(DayDraft.names[i]) bitiş", minute: $days[i].end)
                }
                HStack(spacing: 5) {
                    Toggle("\(DayDraft.names[i]) molası", isOn: $days[i].hasBreak).labelsHidden()
                    if days[i].hasBreak {
                        TimeField("\(DayDraft.names[i]) mola başlangıcı", minute: $days[i].breakStart)
                        Text("–")
                        TimeField("\(DayDraft.names[i]) mola bitişi", minute: $days[i].breakEnd)
                    } else {
                        Text("Mola yok").foregroundStyle(.secondary)
                    }
                }
                Text(hours(WorkingWeek.minutes(in: days[i].intervals))).monospacedDigit()
                Button("Diğer günlere uygula") {
                    for other in days.indices where other != i && days[other].isWorking { days[other].copyHours(from: days[i]) }
                }
                .buttonStyle(.link)
                .font(.caption)
            } else {
                Text("Çalışılmıyor").foregroundStyle(.secondary).gridCellColumns(4)
            }
        }
        .frame(height: 24)
    }

    private func hours(_ minutes: Int) -> String {
        minutes % 60 == 0 ? "\(minutes / 60) sa" : "\(minutes / 60) sa \(minutes % 60) dk"
    }

    private var summary: String {
        let total = days.reduce(0) { $0 + WorkingWeek.minutes(in: $1.intervals) }
        let day = week.typicalDayMinutes
        var text = "Haftada \(hours(total)). Süre yazarken \"1g\", \(hours(day)) demektir."
        if day != vm.project.minutesPerDay {
            text += " Gün olarak girilmiş süreler aynı kalır: 3 günlük görev yine 3 gün sürer, toplam saati değişir."
        }
        return text
    }

    // MARK: Holidays

    private var years: [Int] {
        var result = Set(exceptions.flatMap { [Self.year(of: $0.startDate), Self.year(of: $0.endDate)] })
        result.insert(Self.year(of: vm.project.startDate))
        if let year { result.insert(year) }
        return result.sorted()
    }

    private var shown: [CalendarException] {
        exceptions
            .filter { ex in year.map { (Self.year(of: ex.startDate)...Self.year(of: ex.endDate)).contains($0) } ?? true }
            .sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
    }

    private var holidaysPage: some View {
        VStack(alignment: .leading, spacing: 10) {
            Table(shown, selection: $selection) {
                TableColumn("Ad", value: \.name)
                TableColumn("Tarih") { Text(dates($0)).monospacedDigit() }.width(165)
                TableColumn("Tür") { Text(kind($0)) }.width(170)
            }
            .contextMenu(forSelectionType: String.self) { ids in
                Button("Düzenle…") { edit(ids) }.disabled(ids.count != 1)
                Button("Sil") { remove(ids) }.disabled(ids.isEmpty)
            } primaryAction: { edit($0) }
            .onDeleteCommand { remove(selection) }
            .overlay {
                if shown.isEmpty {
                    ContentUnavailableView(
                        "Tatil Yok", systemImage: "calendar",
                        description: Text("Türkiye tatillerini ekleyin ya da kendi gününüzü girin.")
                    )
                }
            }

            HStack(spacing: 8) {
                Button("Gün Ekle…") {
                    edited = SpecialDayDraft(day: vm.project.startDate - vm.project.startDate % 86_400)
                }
                Button("Düzenle…") { edit(selection) }.disabled(selection.count != 1)
                Button("Sil") { remove(selection) }.disabled(selection.isEmpty)
                Divider().frame(height: 16)
                Button("Türkiye Tatillerini Ekle", action: addTurkeyHolidays)
                Spacer()
                Picker("Yıl", selection: $year) {
                    Text("Tüm Yıllar").tag(Int?.none)
                    ForEach(years, id: \.self) { Text(String($0)).tag(Int?.some($0)) }
                }
                .fixedSize()
            }
            Text(message ?? "Arifeler ve 28 Ekim 13:00'e kadar çalışılan yarım gündür. İleri yıllardaki dini bayramlar hesaplanmış tarihlerdir; resmi duyuruyla karşılaştırın.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .onChange(of: year) { selection = [] }
    }

    private func dates(_ ex: CalendarException) -> String {
        let first = DateText.format(ex.startDate)
        return DateText.isSameDay(ex.startDate, ex.endDate) ? first : "\(first) – \(DateText.format(ex.endDate))"
    }

    private func kind(_ ex: CalendarException) -> String {
        let draft = SpecialDayDraft(ex)
        guard draft.kind == .halfDay else { return draft.kind.rawValue }
        return String(format: "Yarım gün (%02d:%02d'e kadar)", draft.workUntil / 60, draft.workUntil % 60)
    }

    private func edit(_ ids: Set<String>) {
        guard ids.count == 1, let ex = exceptions.first(where: { ids.contains($0.id) }) else { return }
        edited = SpecialDayDraft(ex)
    }

    private func remove(_ ids: Set<String>) {
        exceptions.removeAll { ids.contains($0.id) }
        selection.subtract(ids)
        message = nil
    }

    private func store(_ draft: SpecialDayDraft) {
        guard let calendar = vm.activeCalendar else { return }
        let ex = draft.exception(calendarId: calendar.id)
        if let i = exceptions.firstIndex(where: { $0.id == ex.id }) { exceptions[i] = ex } else { exceptions.append(ex) }
        if year != nil { year = Self.year(of: ex.startDate) }
        message = nil
        // After onChange(of: year), which clears the selection
        DispatchQueue.main.async { selection = [ex.id] }
    }

    private func addTurkeyHolidays() {
        do {
            let missing = try vm.missingTurkeyHolidays(in: exceptions)
            exceptions += missing
            message = missing.isEmpty ? "Türkiye tatilleri zaten ekli." : "2025-2035 için \(missing.count) kayıt eklendi."
        } catch {
            message = "Türkiye tatilleri yüklenemedi: \(error.localizedDescription)"
        }
    }
}

/// Time of day as minutes since midnight, always in 24-hour form.
private struct TimeField: View {
    let title: String
    @Binding var minute: Int

    init(_ title: String, minute: Binding<Int>) {
        self.title = title
        _minute = minute
    }

    var body: some View {
        DatePicker(title, selection: Binding(
            get: { Date(timeIntervalSince1970: TimeInterval(minute % 1440 * 60)) },
            set: { minute = ((Int($0.timeIntervalSince1970) / 60) % 1440 + 1440) % 1440 }
        ), displayedComponents: [.hourAndMinute])
        .labelsHidden()
        .environment(\.timeZone, TimeZone(secondsFromGMT: 0) ?? .current)
        .environment(\.locale, Locale(identifier: "tr_TR"))
        .fixedSize()
    }
}

private struct SpecialDayEditor: View {
    @State var draft: SpecialDayDraft
    let isNew: Bool
    let onSave: (SpecialDayDraft) -> Void
    @Environment(\.dismiss) private var dismiss

    private func day(_ path: WritableKeyPath<SpecialDayDraft, Int64>) -> Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: TimeInterval(draft[keyPath: path])) },
            set: {
                let epoch = Int64($0.timeIntervalSince1970)
                let wasOneDay = draft.firstDay == draft.lastDay
                draft[keyPath: path] = epoch - epoch % 86_400
                if path == \.firstDay, wasOneDay || draft.lastDay < draft.firstDay { draft.lastDay = draft.firstDay }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField("Ad", text: $draft.name, prompt: Text("Örn. Şirket tatili"))
                Picker("Tür", selection: $draft.kind) {
                    ForEach(SpecialDayDraft.Kind.allCases) { Text($0.rawValue).tag($0) }
                }
                DatePicker("İlk Gün", selection: day(\.firstDay), displayedComponents: [.date])
                DatePicker("Son Gün", selection: day(\.lastDay), displayedComponents: [.date])
                if draft.kind == .halfDay {
                    LabeledContent("Çalışma Bitişi") { TimeField("Çalışma Bitişi", minute: $draft.workUntil) }
                }
                if draft.kind == .working {
                    Text("Hafta sonuna denk gelse de olağan saatlerle çalışılır.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .environment(\.timeZone, TimeZone(secondsFromGMT: 0) ?? .current)
            Divider()
            HStack {
                if let problem = draft.problem, !draft.name.isEmpty {
                    Text(problem).font(.caption).foregroundStyle(.red)
                }
                Spacer()
                Button("Vazgeç", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isNew ? "Ekle" : "Tamam") {
                    onSave(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(draft.problem != nil)
            }
            .padding(14)
        }
        .frame(width: 400, height: 310)
    }
}
