import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Çalışma Takvimi", .serialized)
@MainActor
struct WorkCalendarTests {
    private func day(_ text: String) -> Int64 { DateText.parse(text, defaultYear: 2027) ?? 0 }
    private func at(_ text: String, _ hour: Int, _ minute: Int = 0) -> Int64 { day(text) + Int64(hour * 3_600 + minute * 60) }
    private func iv(_ s: String, _ e: String) -> WorkingInterval { WorkingInterval(start: s, end: e) }

    /// Pazartesi 2027-01-04'te başlayan örnek proje
    private func sample() async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.updateProjectSettings(name: "Takvim", startDate: at("04.01", 9), currencyCode: "TRY")
        vm.loadSampleProject()
        await settle(vm)
        return vm
    }

    private func week(_ weekday: [WorkingInterval], sat: [WorkingInterval] = []) -> WorkingWeek {
        WorkingWeek(mon: weekday, tue: weekday, wed: weekday, thu: weekday, fri: weekday, sat: sat, sun: [])
    }

    private func special(_ first: String, _ last: String? = nil, working: Bool = false, hours: [WorkingInterval]? = nil) -> CalendarException {
        var ex = CalendarException(calendarId: "c", name: first, startDate: day(first), endDate: day(last ?? first) + 86_399, isWorking: working)
        ex.intervals = hours
        return ex
    }

    // MARK: Kurallar

    @Test("Yarım gün öğlene kadar çalışılır; hafta sonuna denk gelirse boş kalır")
    func halfDays() {
        let calc = CalendarCalculator(exceptions: [
            special("28.10.2026", hours: [iv("00:00", "13:00")]), special("29.10.2026"), special("31.10.2026", hours: [iv("00:00", "13:00")])
        ])
        #expect(calc.workingIntervals(onDayStart: day("28.10.2026")).map(\.end) == [12 * 60])
        #expect(calc.dayKind(onDayStart: day("28.10.2026")) == .partialHoliday)
        #expect(calc.workingIntervals(onDayStart: day("31.10.2026")).isEmpty && calc.dayKind(onDayStart: day("31.10.2026")) == .dayOff)
        // 3 saat çarşamba, perşembe tatil, 5 saat cuma
        #expect(calc.addWorkingMinutes(480, to: at("28.10.2026", 9)) == at("30.10.2026", 15))
    }

    @Test("Üst üste gelen kayıtlarda çalışma günü tatili, tam tatil yarım günü geçer")
    func overlaps() {
        let half = special("06.01", hours: [iv("00:00", "13:00")]), full = special("05.01", "07.01"), work = special("06.01", working: true)
        for list in [[half, full], [full, half]] {
            #expect(CalendarCalculator(exceptions: list).workingIntervals(onDayStart: day("06.01")).isEmpty)
        }
        #expect(CalendarCalculator(exceptions: [full, work, half]).workingMinutesBetween(start: day("05.01"), end: day("08.01")) == 480)
    }

    @Test("Ek çalışma günü hafta sonunda olağan saatlerle çalışılır")
    func extraWorkingDay() {
        let calc = CalendarCalculator(exceptions: [special("09.01", working: true)]) // Cumartesi
        #expect(calc.workingMinutesBetween(start: day("09.01"), end: day("10.01")) == 480)
        #expect(calc.dayKind(onDayStart: day("09.01")) == .working && calc.dayKind(onDayStart: day("10.01")) == .dayOff)
    }

    @Test("Haftanın günleri 1970 öncesinde de doğrudur")
    func weekdays() {
        let calc = CalendarCalculator()
        #expect(calc.dayKind(onDayStart: -4 * 86_400) == .dayOff) // 28.12.1969 Pazar
        #expect(calc.dayKind(onDayStart: -3 * 86_400) == .working)
        #expect(calc.dayKind(onDayStart: day("10.01.2027")) == .dayOff)
    }

    @Test("Olağan gün en sık görülen süredir; kısa cumartesi onu değiştirmez")
    func typicalDay() {
        let saturday = [iv("09:00", "13:00")]
        #expect(week(WorkingWeek.standard.mon, sat: saturday).typicalDayMinutes == 480)
        #expect(week([], sat: saturday).typicalDayMinutes == 240)
        #expect(week([]).typicalDay.isEmpty)
    }

    @Test("Küsuratlı iş günü: süreler gün olarak okunur ve yazılır")
    func fractionalDay() {
        #expect(DurationAndPredecessorParser.parseDurationMinutes("3g", hoursPerDay: 7.5) == 1_350)
        #expect(DurationAndPredecessorParser.formatDuration(1_350, hoursPerDay: 7.5) == "3g")
        #expect(DurationAndPredecessorParser.formatDuration(675, hoursPerDay: 7.5) == "1.5g")
        #expect(DurationAndPredecessorParser.formatDuration(240, hoursPerDay: 7.5) == "4s")
        #expect(DurationAndPredecessorParser.formatDuration(720) == "1.5g" && DurationAndPredecessorParser.formatDuration(180) == "3s")
    }

    // MARK: Projeye uygulama

    @Test("Saatler değişince gün sayısı ve başlangıç günleri korunur; kaydedilir ve geri alınır")
    func changeHours() async throws {
        let vm = await sample()
        vm.updateTaskStart(id: vm.tasks[5].id, text: "18.01") // kısıt 09:00'da
        await settle(vm)
        let before = vm.tasks
        let dates = before.map { [DateText.format($0.startDate), DateText.format($0.endDate)] }
        let new = week([iv("08:00", "12:00"), iv("13:00", "16:30")]) // 7,5 saat
        vm.updateCalendar(week: new, exceptions: [])
        await settle(vm)
        #expect(vm.project.hoursPerDay == 7.5 && vm.project.hoursPerWeek == 37.5)
        #expect(vm.tasks[1].durationMinutes == 1_350)
        #expect(vm.tasks[1].startDate == at("04.01", 8) && vm.tasks[1].endDate == at("06.01", 16, 30))
        #expect(vm.tasks.map { [DateText.format($0.startDate), DateText.format($0.endDate)] } == dates)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).mproj")
        defer { try? FileManager.default.removeItem(at: url) }
        try vm.document.database.exportSnapshot(to: url)
        let db = try DatabaseManager(fileURL: url)
        #expect(try CalendarRepository(db: db).fetchCalendars(projectId: vm.project.id).map(\.workingWeek) == [new])
        #expect(try TaskRepository(db: db).fetchProject(id: vm.project.id)?.hoursPerDay == 7.5)

        vm.performUndo()
        await settle(vm)
        #expect(vm.activeCalendar?.workingWeek == .standard && vm.project.hoursPerDay == 8)
        #expect(vm.tasks == before)
        vm.performRedo()
        await settle(vm)
        #expect(vm.activeCalendar?.workingWeek == new && vm.tasks[1].durationMinutes == 1_350)
    }

    @Test("Cumartesi çalışılınca proje öne gelir, saat olarak girilen süre değişmez")
    func sixDayWeek() async {
        let vm = await sample()
        vm.updateTaskDuration(id: vm.tasks[8].id, text: "3s")
        await settle(vm)
        let finish = vm.project.finishDate ?? 0
        vm.updateCalendar(week: week([iv("09:00", "15:00")], sat: [iv("09:00", "15:00")]), exceptions: [])
        await settle(vm)
        #expect((vm.project.finishDate ?? 0) < finish)
        #expect(vm.tasks[8].durationMinutes == 180 && vm.tasks[1].durationMinutes == 3 * 360)
        #expect(vm.toastMessage?.contains("Proje bitişi") == true)
        vm.selectedTaskId = vm.tasks[1].id
        vm.addTask()
        await settle(vm)
        #expect(vm.selectedTask?.durationMinutes == 360, "Yeni görev bir iş günü sürmeli")
    }

    @Test("Tatil ekleme ve silme dosyaya yazılır, çizelgeyi kaydırır ve geri alınır")
    func holidays() async throws {
        let vm = await sample()
        let calendar = try #require(vm.activeCalendar)
        var draft = SpecialDayDraft(day: day("05.01"))
        draft.name = "Şirket tatili"
        draft.lastDay = day("06.01")
        vm.updateCalendar(week: calendar.workingWeek, exceptions: [draft.exception(calendarId: calendar.id)])
        await settle(vm)
        #expect(DateText.format(vm.tasks[1].endDate) == "08.01.2027" && vm.tasks[1].durationMinutes == 1_440)
        let repo = CalendarRepository(db: vm.document.database)
        #expect(try repo.fetchExceptions(calendarId: calendar.id) == vm.calendarExceptions)
        vm.performUndo()
        await settle(vm)
        #expect(try repo.fetchExceptions(calendarId: calendar.id).isEmpty)
        #expect(DateText.format(vm.tasks[1].endDate) == "06.01.2027")

        vm.loadTurkeyHolidays()
        await settle(vm)
        #expect(try repo.fetchExceptions(calendarId: calendar.id).count == 134)
        let depth = vm.calendarExceptions
        vm.updateCalendar(week: calendar.workingWeek, exceptions: depth.reversed()) // değişiklik yok
        vm.performUndo()
        await settle(vm)
        #expect(vm.calendarExceptions.isEmpty, "Değişiklik olmayan kayıt geri alma adımı oluşturmamalı")
    }

    // MARK: Ekran taslakları

    @Test("Gün taslağı: saatler okunur, hatalar bulunur, dokunulmayan gün aynen kalır")
    func dayDraft() {
        for d in WorkingWeek.standard.days { #expect(DayDraft(d).intervals == d) }
        let two = [iv("08:00", "10:00"), iv("10:15", "12:00"), iv("13:00", "17:00")]
        #expect(DayDraft(two).intervals == two)

        var d = DayDraft([])
        #expect(!d.isWorking && d.problem == nil)
        d.isWorking = true
        #expect(d.intervals == WorkingWeek.standard.mon)
        d.hasBreak = false
        d.end = 0
        #expect(d.problem == nil && d.intervals == [iv("09:00", "24:00")])
        #expect(WorkingWeek.minutes(in: d.intervals) == 15 * 60)
        d.end = 8 * 60
        #expect(d.problem != nil)
        d.end = 18 * 60; d.hasBreak = true; d.breakEnd = 19 * 60
        #expect(d.problem != nil)
    }

    @Test("Özel gün taslağı kaydı bozmadan açıp kapatır")
    func specialDayDraft() {
        var explicit = special("09.01", working: true, hours: [iv("10:00", "14:00")])
        explicit.name = "Telafi"
        for ex in [special("05.01", "07.01"), special("28.10", hours: [iv("00:00", "13:00")]), special("09.01", working: true), explicit] {
            for _ in 0..<50 { #expect(SpecialDayDraft(ex).exception(calendarId: "c") == ex) } // alan sırası rastgele olmamalı
        }
        var d = SpecialDayDraft(day: day("05.01"))
        #expect(d.problem != nil)
        d.name = "x"
        #expect(d.problem == nil)
        d.lastDay = day("04.01")
        #expect(d.problem != nil)
    }
}
