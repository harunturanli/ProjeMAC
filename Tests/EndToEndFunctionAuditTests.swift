import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Uçtan Uca Tüm Fonksiyon Denetimi")
struct EndToEndFunctionAuditTests {

    @Test("Gerçek TurkeyHolidays.json (2025-2035) eksiksiz yüklenir ve takvime işlenir")
    func realTurkeyHolidaysJSONLoads() throws {
        let jsonURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/ProjeMAC/Resources/TurkeyHolidays.json")
        let data = try Data(contentsOf: jsonURL)
        let exceptions = try CalendarCalculator.loadTurkeyHolidays(from: data, calendarId: "cal-tr")
        // 11 yıl × 7 sabit tatil (77) + 11 adet 28 Ekim + 23 dini bayram + 23 arife = 134 kayıt
        #expect(exceptions.count == 134)
        #expect(exceptions.contains { $0.name.contains("Cumhuriyet Bayramı (2026)") })
        #expect(exceptions.contains { $0.name.contains("Ramazan Bayramı 2026") })
    }

    @Test("Kısıt çakışması (MSO öncülden önce) tespit edilir ve çözüm önerisi sunar")
    func constraintConflictDetectionAndResolution() async {
        let start: Int64 = 1_767_603_600 // 2026-01-05 09:00 UTC (Pazartesi)
        let project = Project(id: "p-con", name: "Kısıt Test", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        // T1: 3 gün (Pzt-Çar), T2: T1'den sonra başlamalı (Perşembe) ama MSO=Salı kısıtı verilmiş -> ÇAKIŞMA!
        let t1 = TaskItem(id: "T1", projectId: "p-con", name: "Öncül", durationMinutes: 1440, startDate: start, endDate: start)
        let t2 = TaskItem(
            id: "T2",
            projectId: "p-con",
            name: "Kısıtlı Görev",
            durationMinutes: 480,
            startDate: start,
            endDate: start,
            constraintType: .MSO,
            constraintDate: start + 86_400 // Salı -> Perşembe'den önce!
        )
        let dep = TaskDependency(projectId: "p-con", predecessorId: "T1", successorId: "T2", type: .FS)

        let res = await SchedulingEngine().schedule(project: project, tasks: [t1, t2], dependencies: [dep], calendar: calc)
        #expect(res.violations.count == 1)
        #expect(res.violations[0].kind == .constraintConflict)
        #expect(res.violations[0].resolutions.first?.actionType == "relax_constraint")
    }

    @Test("Tam yaşam döngüsü: SQLite + CPM + Kaynak Maliyeti + Baseline + XML + CSV + PDF + PNG")
    func fullEndToEndWorkflow() async throws {
        let db = try DatabaseManager(inMemory: true)
        let project = try ProjectTemplateFactory.seedStarterProject(in: db, name: "Tam Yaşam Döngüsü")
        let taskRepo = TaskRepository(db: db)
        let resRepo = ResourceRepository(db: db)
        let baseRepo = BaselineRepository(db: db)

        var tasks = try taskRepo.fetchTasks(projectId: project.id)
        let deps = try taskRepo.fetchDependencies(projectId: project.id)
        let resources = try resRepo.fetchResources(projectId: project.id)
        #expect(!tasks.isEmpty && !resources.isEmpty)

        // Kaynak ata ve maliyet hesapla: T1 (2 gün = 16 saat) × 1200 TRY/saat = 19.200 TRY + 800 sabit = 20.000 TRY
        let targetIdx = 1
        let asg = ResourceAssignment(taskId: tasks[targetIdx].id, resourceId: resources[0].id, units: 1.0, workMinutes: tasks[targetIdx].durationMinutes, plannedCost: 19200)
        try resRepo.saveAssignment(asg)
        tasks[targetIdx].fixedCost = 800
        tasks[targetIdx].calculatedCost = 19200

        let calc = CalendarCalculator(workingWeek: .standard)
        let scheduled = await SchedulingEngine().schedule(project: project, tasks: tasks, dependencies: deps, calendar: calc)
        #expect(scheduled.violations.isEmpty)
        // Özet görev (index 0) toplam maliyeti 20.000 TRY olarak yuvarlanmalı
        #expect(scheduled.tasks[0].calculatedCost == 20000.0)

        // Baseline al, sonra T1'i 1 gün uzat -> +1 gün sapma doğrula
        let b0 = try baseRepo.captureBaseline(projectId: project.id, slotNumber: 0, name: "Baseline 0", tasks: scheduled.tasks)
        let bTasks = try baseRepo.fetchBaselineTasks(baselineId: b0.id)

        var delayed = scheduled.tasks
        delayed[1].durationMinutes += 480
        let rescheduled = await SchedulingEngine().schedule(project: project, tasks: delayed, dependencies: deps, calendar: calc)
        let variances = BaselineEngine.computeVariances(tasks: rescheduled.tasks, baselineTasks: bTasks, calendar: calc)
        #expect(variances[delayed[1].id]?.finishVarianceDays == 1.0)

        // MSPDI XML, CSV, PDF, PNG hepsi hatasız üretilmeli
        let xml = MSPDIXMLExporter.exportXML(project: project, tasks: rescheduled.tasks, dependencies: deps, resources: resources, assignments: [asg])
        let reimported = try MSPDIXMLImporter.importXML(data: Data(xml.utf8))
        #expect(reimported.tasks.count == rescheduled.tasks.count)

        let csv = SpreadsheetIO.exportCSV(project: project, tasks: rescheduled.tasks, dependencies: deps)
        #expect(csv.starts(with: [0xEF, 0xBB, 0xBF]))

        let pdf = try PDFExportEngine.exportPDF(project: project, tasks: rescheduled.tasks)
        #expect(String(decoding: pdf.prefix(5), as: UTF8.self) == "%PDF-")

        let png = try PDFExportEngine.exportPNG(project: project, tasks: rescheduled.tasks)
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }
}
