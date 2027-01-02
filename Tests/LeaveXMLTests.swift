import AppKit
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("MS Project XML İzinleri", .serialized)
@MainActor
struct LeaveXMLTests {
    private func day(_ text: String) -> Int64 { DateText.parse(text, defaultYear: 2027) ?? 0 }

    private func leave(_ name: String, _ first: String, _ last: String? = nil, until: String? = nil) -> CalendarException {
        var ex = CalendarException(calendarId: "", name: name, startDate: day(first), endDate: day(last ?? first) + 86_399)
        ex.intervals = until.map { [WorkingInterval(start: "00:00", end: $0)] }
        return ex
    }

    /// Ad, ilk gün, son gün ve yarım günde çalışmanın bittiği dakika
    private func text(_ leaves: [CalendarException]) -> [String] {
        leaves.map { "\($0.name) \(DateText.format($0.startDate))-\(DateText.format($0.endDate)) \(ResourceLoadEngine.leaveStart($0).map(String.init) ?? "tam")" }
    }

    private func export(_ leaves: [String: [CalendarException]], resources: [ResourceItem], holidays: [CalendarException] = []) -> String {
        MSPDIXMLExporter.exportXML(
            project: Project(name: "P", startDate: day("04.01") + 32_400, defaultCalendarId: "c"), tasks: [], dependencies: [],
            resources: resources, assignments: [], calendar: WorkCalendar(id: "c", projectId: "p"), calendarExceptions: holidays, resourceLeaves: leaves
        )
    }

    private func read(_ xml: String) throws -> ImportedProjectBundle { try MSPDIXMLImporter.importXML(data: Data(xml.utf8)) }

    /// Standart takvim (UID 1) ve kaynak takvimleri olan dosya; kaynak UID 5, takvim UID 9
    private func file(_ calendars: String, type: Int = 1) -> String {
        """
        <?xml version="1.0"?><Project xmlns="http://schemas.microsoft.com/project"><Name>X</Name><CalendarUID>1</CalendarUID><Calendars>
        <Calendar><UID>1</UID><Name>Standart</Name><IsBaseCalendar>1</IsBaseCalendar><BaseCalendarUID>-1</BaseCalendarUID>
        <Exceptions>\(exception("Bayram", "2027-01-06", "2027-01-06"))</Exceptions></Calendar>\(calendars)</Calendars><Tasks/>
        <Resources><Resource><UID>5</UID><Name>Ali</Name><Type>\(type)</Type><CalendarUID>9</CalendarUID></Resource></Resources></Project>
        """
    }

    private func exception(_ name: String, _ from: String, _ to: String, _ hours: [(String, String)] = []) -> String {
        let times = hours.map { "<WorkingTime><FromTime>\($0.0):00</FromTime><ToTime>\($0.1):00</ToTime></WorkingTime>" }.joined()
        return "<Exception><TimePeriod><FromDate>\(from)T00:00:00</FromDate><ToDate>\(to)T23:59:00</ToDate></TimePeriod><Name>\(name)</Name><Type>1</Type><DayWorking>\(hours.isEmpty ? 0 : 1)</DayWorking>\(times.isEmpty ? "" : "<WorkingTimes>\(times)</WorkingTimes>")</Exception>"
    }

    private func own(_ body: String, base: Int = 1) -> String {
        "<Calendar><UID>9</UID><Name>Ali</Name><IsBaseCalendar>0</IsBaseCalendar><BaseCalendarUID>\(base)</BaseCalendarUID>\(body)</Calendar>"
    }

    @Test("İzinler doğru kaynağa bağlı olarak yazılıp okunur, proje takvimine karışmaz")
    func roundtrip() throws {
        let people = ["Ayşe", "Ali & Veli", "Can"].map { ResourceItem(id: $0, projectId: "p", name: $0) }
        let xml = export(
            ["Ayşe": [leave("Yıllık <izin>", "08.01", "12.01"), leave("Doktor", "20.01", until: "12:00")], "Can": [leave("Rapor", "05.01")]],
            resources: people, holidays: [leave("Bayram", "06.01")]
        )
        let bundle = try read(xml)
        let found = bundle.resources.map { text(bundle.resourceLeaves[$0.id] ?? []) }
        #expect(found == [["Yıllık <izin> 08.01.2027-12.01.2027 tam", "Doktor 20.01.2027-20.01.2027 720"], [], ["Rapor 05.01.2027-05.01.2027 tam"]])
        #expect(bundle.calendar?.exceptions.map(\.name) == ["Bayram"] && bundle.calendar?.name == "Standart")
        #expect(bundle.skippedLeaveCount == 0 && bundle.calendar?.skippedCount == 0)
    }

    @Test("Dosya MS Project'in beklediği yapıda: UID'ler eşleşir, alan sırası doğru, tarihler örtüşmez")
    func structure() throws {
        let people = [ResourceItem(id: "a", projectId: "p", name: "A"), ResourceItem(id: "b", projectId: "p", name: "B")]
        let doc = try XMLDocument(xmlString: export(["b": [leave("Uzun", "04.01", "15.01"), leave("Yarım", "08.01", until: "12:00"), leave("Uzun2", "14.01", "20.01")]], resources: people))
        func values(_ path: String) throws -> [String] { try doc.nodes(forXPath: path).compactMap(\.stringValue) }
        let c = "//*[local-name()='Calendar']", r = "//*[local-name()='Resource']"
        #expect(try values(c + "/*[local-name()='UID']") == ["1", "3"])
        #expect(try values(c + "/*[local-name()='BaseCalendarUID']") == ["-1", "1"])
        #expect(try values(c + "/*[local-name()='IsBaseCalendar']") == ["1", "0"])
        #expect(try values(r + "/*[local-name()='CalendarUID']") == ["3"])
        #expect(try values(r + "[2]/*[last()]") == ["3"], "CalendarUID, CostPerUse'dan sonra gelmeli")
        let from = try values(c + "[2]//*[local-name()='FromDate']"), to = try values(c + "[2]//*[local-name()='ToDate']")
        let isOrdered = zip(to, from.dropFirst()).allSatisfy { $0 < $1 }
        #expect(from.count == 2 && isOrdered)
        let plain = export([:], resources: people)
        #expect(plain.components(separatedBy: "<Calendar>").count == 2 && plain.components(separatedBy: "CalendarUID>").count == 5)
    }

    @Test("Yarım gün izin tatil gününü çalışma gününe çevirmez")
    func halfDayOnHoliday() throws {
        let ali = [ResourceItem(id: "a", projectId: "p", name: "Ali")]
        let bundle = try read(export(["a": [leave("Yarım", "05.01", "09.01", until: "12:00")]], resources: ali, holidays: [leave("Bayram", "06.01")]))
        #expect(text(bundle.resourceLeaves.values.first ?? []) == ["Yarım 05.01.2027-05.01.2027 720", "Yarım 07.01.2027-08.01.2027 720"])
    }

    @Test("Başka dosyalardaki kaynak takvimleri: desteklenmeyenler sayılır, izin olmayanlar izin sayılmaz")
    func foreignFiles() throws {
        let full = [("09:00", "12:00"), ("13:00", "18:00")]
        let b = try read(file(own("<Exceptions>" + [
            exception("", "2027-01-11", "2027-01-12"), exception("Öğleye kadar", "2027-01-13", "2027-01-13", [("09:00", "12:00")]),
            exception("Değişmeyen", "2027-01-14", "2027-01-14", full), exception("Öğleden sonra", "2027-01-15", "2027-01-15", [("13:00", "18:00")]),
            exception("Cumartesi mesaisi", "2027-01-16", "2027-01-16", full)
        ].joined() + "</Exceptions>")))
        #expect(text(b.resourceLeaves.values.first ?? []) == ["İzin 11.01.2027-12.01.2027 tam", "Öğleye kadar 13.01.2027-13.01.2027 720"])
        #expect(b.skippedLeaveCount == 2 && b.calendar?.exceptions.count == 1)

        let friday = try read(file(own("<WeekDays><WeekDay><DayType>6</DayType><DayWorking>0</DayWorking></WeekDay></WeekDays>")))
        #expect(friday.resourceLeaves.isEmpty && friday.skippedLeaveCount == 1, "Cuma çalışmayan kişi desteklenmiyor; söylenmeli")
        let old = try read(file(own("<WeekDays><WeekDay><DayType>0</DayType><DayWorking>0</DayWorking><TimePeriod><FromDate>2027-02-01T00:00:00</FromDate><ToDate>2027-02-02T23:59:00</ToDate></TimePeriod></WeekDay></WeekDays>")))
        #expect(text(old.resourceLeaves.values.first ?? []) == ["İzin 01.02.2027-02.02.2027 tam"] && old.skippedLeaveCount == 0)
        #expect(try read(file(own(""))).resourceLeaves.isEmpty)
        #expect(try read(file("")).resourceLeaves.isEmpty, "Olmayan takvim numarası izin getirmemeli")
        #expect(try read(file(own("<Exceptions>\(exception("X", "2027-01-11", "2027-01-11"))</Exceptions>"), type: 0)).resourceLeaves.isEmpty)
        #expect(try read(file(own("<Exceptions>\(exception("X", "2027-01-11", "2027-01-11"))</Exceptions>", base: 9))).resourceLeaves.count == 1, "Kendine bağlı takvim sonsuz döngü olmamalı")
    }

    @Test("Uygulamada dışa ve içe aktarma izinleri taşır, kaydeder ve tek adımda geri alınır")
    func inApp() async throws {
        let source = ProjectViewModel(document: ProjectDocument())
        await settle(source)
        source.loadSmallProject()
        await settle(source)
        let used = try #require(source.assignments.first { a in source.tasks.contains { $0.id == a.taskId && $0.percentComplete == 0 } })
        let task = try #require(source.tasks.first { $0.id == used.taskId })
        let start = task.startDate - task.startDate % 86_400
        source.updateLeaves(of: used.resourceId, [CalendarException(calendarId: "", name: "Yıllık izin", startDate: start, endDate: start + 86_399)])
        await settle(source)
        #expect(source.overloads.contains { $0.isLeave })
        let document = ProjectDocument()
        let target = ProjectViewModel(document: document)
        await settle(target)
        target.addResource(name: "Eski", type: .work, standardRate: 0, costPerUse: 0, maxUnits: 1)
        await settle(target)
        let old = try #require(target.resources.first)
        target.updateLeaves(of: old.id, [leave("Eski izin", "01.03")])
        await settle(target)
        var file = Data()
        try withTemporaryFile(file, ext: "xml") { url in
            try withSavePanelReturning(url) { source.exportMSPDIXMLDialog() }
            file = try Data(contentsOf: url)
        }
        try await importFile(file, ext: "xml", into: target) { target.importMSPDIXMLDialog() }
        await settle(target)
        #expect(target.resourceLeaves.map(\.name) == ["Yıllık izin"] && target.overloads.map(target.describe) == source.overloads.map(source.describe))
        #expect(target.calendarExceptions.isEmpty)
        let again = ProjectViewModel(document: document)
        #expect(again.resourceLeaves == target.resourceLeaves && again.calendars.count == 2)

        target.performUndo()
        await settle(target)
        #expect(target.leaves(of: old.id).map(\.name) == ["Eski izin"] && target.resourceLeaves.count == 1 && target.tasks.isEmpty)
    }
}
