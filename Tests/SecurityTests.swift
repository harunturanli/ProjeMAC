import Foundation
import GRDB
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

/// SECURITY_AUDIT.md içindeki bulguların yeniden ortaya çıkmasını önler.
@Suite("Güvenlik")
@MainActor
struct SecurityTests {
    private func xml(_ task: String = "", head: String = "", tail: String = "", doctype: String = "") -> Data {
        Data("<?xml version=\"1.0\"?>\(doctype)<Project>\(head)<Tasks><Task><UID>1</UID><Name>A</Name>\(task)</Task></Tasks>\(tail)</Project>".utf8)
    }

    private func schedule(_ project: Project, _ tasks: [TaskItem]) -> Int {
        SchedulingEngine.compute(project: project, tasks: tasks, dependencies: [], calendar: CalendarCalculator()).tasks.count
    }

    /// Bir görevli proje dosyası, `sql` uygulanmış olarak
    private func projectFile(_ sql: String) throws -> Data {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let database = try DatabaseManager(fileURL: folder.appendingPathComponent("a.mproj"))
        let project = try ProjectTemplateFactory.createEmptyProject(in: database)
        try TaskRepository(db: database).saveTask(
            TaskItem(id: "t", projectId: project.id, name: "A", startDate: project.startDate, endDate: project.startDate)
        )
        try database.write { try $0.execute(sql: sql) }
        let copy = folder.appendingPathComponent("b.mproj")
        try database.exportSnapshot(to: copy)
        return try Data(contentsOf: copy)
    }

    // MARK: SEC-03, SEC-04, SEC-09, SEC-13

    @Test("XML'deki aşırı sayılar uygulamayı kapatmaz", arguments: ["-9223372036854775808", "9223372036854775807", "0", "4000000"])
    func extremeNumbers(number: String) throws {
        let bundle = try MSPDIXMLImporter.importXML(data: xml(
            "<OutlineLevel>\(number)</OutlineLevel><Duration>PT\(number)H0M0S</Duration>",
            head: """
            <MinutesPerDay>\(number)</MinutesPerDay><MinutesPerWeek>\(number)</MinutesPerWeek><CalendarUID>1</CalendarUID>
            <Calendars><Calendar><UID>1</UID><IsBaseCalendar>1</IsBaseCalendar><Exceptions><Exception><TimePeriod><FromDate>2026-01-01T00:00:00</FromDate>
            <ToDate>2027-01-01T00:00:00</ToDate></TimePeriod><Type>2</Type><Month>\(number)</Month><MonthDay>\(number)</MonthDay></Exception></Exceptions></Calendar></Calendars>
            """,
            tail: """
            <Resources><Resource><UID>1</UID><Name>R</Name><MaxUnits>1e308</MaxUnits></Resource></Resources>
            <Assignments><Assignment><TaskUID>1</TaskUID><ResourceUID>1</ResourceUID><Units>1e308</Units></Assignment></Assignments>
            """
        ))
        #expect((0...ImportLimits.maxOutlineLevel).contains(bundle.tasks[0].outlineLevel))
        #expect(bundle.project.hoursPerDay == 8 && bundle.project.hoursPerWeek == 40 && bundle.project.minutesPerDay == 480)
        #expect(bundle.resources[0].maxUnits <= 1_000_000_000 && bundle.assignments[0].units <= 1_000_000_000)
        #expect(schedule(bundle.project, SummaryRollupEngine.recomputeWBSCodes(tasks: bundle.tasks)) == 1)
    }

    @Test("Gerçek çalışma süreleri ve seviyeler XML'den aynen alınır")
    func usualNumbers() throws {
        let bundle = try MSPDIXMLImporter.importXML(data: xml(
            "<OutlineLevel>3</OutlineLevel>", head: "<MinutesPerDay>450</MinutesPerDay><MinutesPerWeek>2250</MinutesPerWeek>"
        ))
        #expect(bundle.project.hoursPerDay == 7.5 && bundle.project.hoursPerWeek == 37.5 && bundle.tasks[0].outlineLevel == 2)
    }

    @Test("Bozuk değerli ya da yabancı SQL içeren proje dosyası açılmaz", arguments: [
        "UPDATE projects SET hours_per_day = 1e300", "UPDATE projects SET start_date = 9223372036854775807",
        "UPDATE tasks SET end_date = -9223372036854775807", "UPDATE tasks SET duration_minutes = 9223372036854775807",
        "UPDATE tasks SET outline_level = 4000000000", "UPDATE tasks SET start_date = 'metin'",
        "CREATE TRIGGER z AFTER UPDATE ON tasks BEGIN UPDATE projects SET name = 'X'; END", "CREATE VIEW z AS SELECT 1",
        "CREATE VIRTUAL TABLE z USING fts5(a)"
    ])
    func unusableProjectFile(sql: String) throws {
        let data = try projectFile(sql)
        #expect(throws: UserError.self) { try BackupArchive.inspect(data, name: "A") }
    }

    @Test("Sınırdaki değerlerle dosya açılır ve çizelge hesaplanır", arguments: [
        "SELECT 1", "UPDATE projects SET start_date = 10000000000000, hours_per_day = 1000000",
        "UPDATE projects SET start_date = -10000000000000; UPDATE tasks SET start_date = -10000000000000, end_date = 10000000000000, duration_minutes = 1000000000000"
    ])
    func acceptedProjectFile(sql: String) throws {
        try withTemporaryFile(try projectFile(sql), ext: "mproj") { url in
            let repository = TaskRepository(db: try DatabaseManager(fileURL: url))
            let project = try #require(try repository.fetchProject())
            let tasks = try repository.fetchTasks(projectId: project.id)
            #expect(schedule(project, tasks) == 1 && project.minutesPerDay > 0)
        }
        #expect(WorkingInterval(start: "9223372036854775807:00", end: "24:00").minutes == nil)
    }

    @Test("Dış XML varlıkları okunmaz, çoğalan varlıklar reddedilir")
    func entities() throws {
        try withTemporaryFile(Data("GIZLI".utf8), ext: "txt") { url in
            let bundle = try? MSPDIXMLImporter.importXML(data: xml(
                "<Notes>&x;</Notes>", doctype: "<!DOCTYPE Project [<!ENTITY x SYSTEM \"\(url.absoluteString)\">]>"
            ))
            #expect(bundle?.tasks.first?.notes?.contains("GIZLI") != true)
        }
        let levels = (1...9).map { "<!ENTITY a\($0) \"\(String(repeating: "&a\($0 - 1);", count: 10))\">" }.joined()
        #expect(throws: UserError.self) {
            try MSPDIXMLImporter.importXML(data: xml("<Notes>&a9;</Notes>", doctype: "<!DOCTYPE Project [<!ENTITY a0 \"xxxxxxxxxx\">\(levels)]>"))
        }
    }

    @Test("Çok büyük dosya okunmadan reddedilir")
    func largeFile() throws {
        try withTemporaryFile(Data(count: 11), ext: "xml") { url in
            #expect(throws: CocoaError.self) { try ImportFile.read(url, limit: 10) }
            let whole = try ImportFile.read(url, limit: 11)
            #expect(whole.count == 11)
        }
        #expect(throws: UserError.self) {
            try HolidayCatalog(data: Data(#"{"version":1,"generated":"2099-01-01","firstYear":2025,"lastYear":900000000000,"names":[["A","","","",""]],"countries":{"TR":{"h":[[20260101,0,1]]}}}"#.utf8))
        }
    }
}
