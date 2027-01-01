import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("MS Project XML Takvimi", .serialized)
@MainActor
struct CalendarXMLTests {
    private func day(_ text: String) -> Int64 { DateText.parse(text, defaultYear: 2027) ?? 0 }
    private func iv(_ s: String, _ e: String) -> WorkingInterval { WorkingInterval(start: s, end: e) }

    private func special(_ name: String, _ first: String, _ last: String? = nil, working: Bool = false, hours: [WorkingInterval]? = nil) -> CalendarException {
        var ex = CalendarException(calendarId: "", name: name, startDate: day(first), endDate: day(last ?? first) + 86_399, isWorking: working)
        ex.intervals = hours
        return ex
    }

    private func roundtrip(_ week: WorkingWeek, _ exceptions: [CalendarException]) throws -> ImportedCalendar {
        let xml = MSPDIXMLExporter.exportXML(
            project: Project(name: "P", startDate: day("04.01") + 32_400, defaultCalendarId: "c"), tasks: [], dependencies: [],
            resources: [], assignments: [], calendar: WorkCalendar(id: "c", projectId: "p", name: "A & B", workingWeek: week), calendarExceptions: exceptions
        )
        return try #require(try MSPDIXMLImporter.importXML(data: Data(xml.utf8)).calendar)
    }

    private func imported(_ calendars: String, header: String = "<CalendarUID>1</CalendarUID>") throws -> ImportedCalendar? {
        let xml = "<?xml version=\"1.0\"?><Project xmlns=\"http://schemas.microsoft.com/project\"><Name>X</Name>\(header)<Calendars>\(calendars)</Calendars><Tasks/></Project>"
        return try MSPDIXMLImporter.importXML(data: Data(xml.utf8)).calendar
    }

    @Test("Saatler ve özel günler yazılıp aynı anlamla okunur")
    func roundtripKeepsMeaning() throws {
        let weekday = [iv("08:00", "12:00"), iv("13:00", "16:30")]
        let week = WorkingWeek(mon: weekday, tue: weekday, wed: weekday, thu: weekday, fri: [iv("08:00", "13:00")], sat: [], sun: [iv("20:00", "24:00")])
        let exceptions = [
            special("Şirket <tatili>", "05.01", "07.01"), special("Yarım", "13.01", hours: [iv("00:00", "13:00")]),
            special("Telafi", "16.01", working: true), special("Özel saat", "20.01", working: true, hours: [iv("10:00", "19:00")])
        ]
        let result = try roundtrip(week, exceptions)
        #expect(result.name == "A & B" && result.week == week && result.skippedCount == 0)
        #expect(result.exceptions.map(\.name) == exceptions.map(\.name))
        #expect(result.exceptions.map(\.isWorking) == [false, false, true, true])
        #expect(result.exceptions.map(\.startDate) == exceptions.map(\.startDate) && result.exceptions.map(\.endDate) == exceptions.map(\.endDate))
        #expect(result.exceptions[2].intervals == nil, "Telafi günü olağan saatleri izlemeli")
        let (a, b) = (CalendarCalculator(workingWeek: week, exceptions: exceptions), CalendarCalculator(workingWeek: result.week, exceptions: result.exceptions))
        for d in 0..<40 {
            let start = day("01.01") + Int64(d) * 86_400
            #expect(a.workingIntervals(onDayStart: start).elementsEqual(b.workingIntervals(onDayStart: start), by: ==), "\(DateText.format(start))")
            #expect(a.dayKind(onDayStart: start) == b.dayKind(onDayStart: start))
        }
    }

    @Test("Türkiye tatillerinin 11 yılı gün gün aynı kalır ve yazılan günler çakışmaz")
    func turkeyHolidays() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/ProjeMAC/Resources/TurkeyHolidays.json")
        let holidays = try CalendarCalculator.loadTurkeyHolidays(from: Data(contentsOf: url), calendarId: "c")
        let clock = ContinuousClock.now
        let result = try roundtrip(.standard, holidays)
        #expect(clock.duration(to: .now) < .seconds(1))
        let (a, b) = (CalendarCalculator(exceptions: holidays), CalendarCalculator(exceptions: result.exceptions))
        let first = day("01.01.2025")
        let different = (0..<4_017).map { first + Int64($0) * 86_400 }
            .filter { !a.workingIntervals(onDayStart: $0).elementsEqual(b.workingIntervals(onDayStart: $0), by: ==) }
        #expect(different.map(DateText.format).isEmpty)
        let sorted = result.exceptions.sorted { $0.startDate < $1.startDate }
        #expect(zip(sorted, sorted.dropFirst()).allSatisfy { $0.endDate < $1.startDate })
    }

    @Test("MS Project düzenindeki dosya: temel takvim, yıllık tatil, dönemsel hafta ve başka takvimler")
    func projectStyleFile() throws {
        func weekDay(_ type: Int, _ hours: String?) -> String {
            guard let hours else { return "<WeekDay><DayType>\(type)</DayType><DayWorking>0</DayWorking></WeekDay>" }
            return "<WeekDay><DayType>\(type)</DayType><DayWorking>1</DayWorking><WorkingTimes><WorkingTime><FromTime>\(hours):00:00</FromTime><ToTime>17:00:00</ToTime></WorkingTime></WorkingTimes></WeekDay>"
        }
        func exception(_ name: String, _ from: String, _ to: String, _ rest: String) -> String {
            "<Exception><EnteredByOccurrences>0</EnteredByOccurrences><TimePeriod><FromDate>\(from)T00:00:00</FromDate><ToDate>\(to)T23:59:00</ToDate></TimePeriod><Name>\(name)</Name>\(rest)<DayWorking>0</DayWorking></Exception>"
        }
        let base = "<Calendar><UID>1</UID><Name>Standard</Name><IsBaseCalendar>1</IsBaseCalendar><BaseCalendarUID>-1</BaseCalendarUID><WeekDays>"
            + weekDay(1, nil) + (2...6).map { weekDay($0, "08") }.joined() + weekDay(7, nil)
            // 2003 biçimindeki tekrar; Exceptions varken ikinci kez sayılmamalı
            + "<WeekDay><DayType>0</DayType><DayWorking>0</DayWorking><TimePeriod><FromDate>2027-02-01T00:00:00</FromDate><ToDate>2027-02-01T23:59:00</ToDate></TimePeriod></WeekDay>"
            + "</WeekDays><Exceptions>"
            + exception("Yılbaşı", "2026-01-01", "2029-12-31", "<Occurrences>4</Occurrences><Type>2</Type><Month>0</Month><MonthDay>1</MonthDay>")
            + exception("Tatil", "2027-02-01", "2027-02-02", "<Occurrences>2</Occurrences><Type>1</Type>")
            + exception("Her cuma", "2027-01-01", "2027-12-31", "<Type>6</Type><DaysOfWeek>32</DaysOfWeek>")
            + "</Exceptions><WorkWeeks><WorkWeek><TimePeriod><FromDate>2027-06-01T00:00:00</FromDate><ToDate>2027-08-31T23:59:00</ToDate></TimePeriod><Name>Yaz</Name><WeekDays>"
            + weekDay(2, nil) + "</WeekDays></WorkWeek></WorkWeeks></Calendar>"
        let other = "<Calendar><UID>3</UID><Name>Ahmet</Name><IsBaseCalendar>0</IsBaseCalendar><BaseCalendarUID>1</BaseCalendarUID><WeekDays>\(weekDay(6, "10"))</WeekDays></Calendar>"

        let result = try #require(try imported(other + base))
        #expect(result.name == "Standard")
        #expect(result.week.mon == [iv("08:00", "17:00")] && result.week.fri == result.week.mon && result.week.sat.isEmpty && result.week.sun.isEmpty)
        #expect(result.exceptions.filter { $0.name == "Yılbaşı" }.map { DateText.format($0.startDate) } == ["01.01.2026", "01.01.2027", "01.01.2028", "01.01.2029"])
        #expect(result.exceptions.count == 5 && result.skippedCount == 2, "Her cuma ve Yaz alınmamalı")

        let derived = try #require(try imported(other + base, header: "<CalendarUID>3</CalendarUID>"))
        #expect(derived.week.fri == [iv("10:00", "17:00")] && derived.week.mon == [iv("08:00", "17:00")])
        #expect(derived.exceptions.count == 5)
    }

    @Test("2003 biçimindeki özel günler okunur; takvimsiz ve hiç çalışılmayan takvimli dosya mevcut takvimi bozmaz")
    func oldAndMissing() throws {
        let old = try #require(try imported("<Calendar><UID>1</UID><Name>S</Name><WeekDays><WeekDay><DayType>0</DayType><DayWorking>0</DayWorking><TimePeriod><FromDate>2027-02-01T00:00:00</FromDate><ToDate>2027-02-03T23:59:00</ToDate></TimePeriod></WeekDay></WeekDays></Calendar>"))
        #expect(old.week == .standard && old.exceptions.count == 1 && old.exceptions[0].endDate == day("03.02") + 86_399)
        #expect(try imported("") == nil)
        let closed = (1...7).map { "<WeekDay><DayType>\($0)</DayType><DayWorking>0</DayWorking></WeekDay>" }.joined()
        #expect(try imported("<Calendar><UID>1</UID><WeekDays>\(closed)</WeekDays></Calendar>") == nil)
    }

    @Test("Uygulamada içe aktarma takvimi değiştirir, tarihler aynı kalır ve tek adımda geri alınır")
    func importInApp() async throws {
        let source = ProjectViewModel(document: ProjectDocument())
        await settle(source)
        source.updateProjectSettings(name: "Kaynak", startDate: day("04.01") + 32_400, currencyCode: "TRY")
        source.loadSampleProject()
        await settle(source)
        let hours = [iv("08:00", "12:00"), iv("13:00", "16:30")]
        let calendar = try #require(source.activeCalendar)
        var holiday = special("Tatil", "05.01")
        holiday.calendarId = calendar.id
        source.updateCalendar(week: WorkingWeek(mon: hours, tue: hours, wed: hours, thu: hours, fri: hours, sat: hours, sun: []), exceptions: [holiday])
        await settle(source)
        func export(_ calendar: WorkCalendar?) -> Data {
            Data(MSPDIXMLExporter.exportXML(
                project: source.project, tasks: source.tasks, dependencies: source.dependencies, resources: source.resources,
                assignments: source.assignments, calendar: calendar, calendarExceptions: source.calendarExceptions
            ).utf8)
        }

        let target = ProjectViewModel(document: ProjectDocument())
        await settle(target)
        try withTemporaryFile(export(source.activeCalendar), ext: "xml") { url in
            try withOpenPanelReturning(url) { target.importMSPDIXMLDialog() }
        }
        await settle(target)
        #expect(target.activeCalendar?.workingWeek == source.activeCalendar?.workingWeek)
        #expect(target.project.hoursPerDay == 7.5 && target.project.hoursPerWeek == 45)
        #expect(target.tasks.map(\.startDate) == source.tasks.map(\.startDate) && target.tasks.map(\.endDate) == source.tasks.map(\.endDate))
        #expect(target.tasks.map(\.durationMinutes) == source.tasks.map(\.durationMinutes))
        let repo = CalendarRepository(db: target.document.database)
        #expect(try repo.fetchExceptions(calendarId: #require(target.activeCalendar).id).map(\.name) == ["Tatil"])

        target.performUndo()
        await settle(target)
        #expect(target.tasks.isEmpty && target.activeCalendar?.workingWeek == .standard && target.calendarExceptions.isEmpty)

        target.loadTurkeyHolidays()
        await settle(target)
        try withTemporaryFile(export(nil), ext: "xml") { url in
            try withOpenPanelReturning(url) { target.importMSPDIXMLDialog() }
        }
        await settle(target)
        #expect(target.calendarExceptions.count == 134 && target.tasks.count == 12, "Takvimsiz dosya mevcut takvimi korumalı")
    }
}
