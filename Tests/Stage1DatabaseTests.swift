import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 1 — Veritabanı Şeması ve Repository Testleri")
struct Stage1DatabaseTests {

    @Test("Şablon proje ve tüm ilişkisel tablolar eksiksiz oluşur")
    func starterProjectCreationAndFetch() throws {
        let db = try DatabaseManager(inMemory: true)
        let project = try ProjectTemplateFactory.seedStarterProject(in: db, name: "Test İnşaat Projesi")

        let taskRepo = TaskRepository(db: db)
        let resRepo = ResourceRepository(db: db)
        let calRepo = CalendarRepository(db: db)

        let fetchedProject = try taskRepo.fetchProject(id: project.id)
        #expect(fetchedProject?.name == "Test İnşaat Projesi")
        #expect(fetchedProject?.currencyCode == "TRY")

        let tasks = try taskRepo.fetchTasks(projectId: project.id)
        #expect(tasks.count == 4)
        #expect(tasks[0].taskType == .summary)
        #expect(tasks[3].taskType == .milestone)

        let deps = try taskRepo.fetchDependencies(projectId: project.id)
        #expect(deps.count == 2)
        #expect(deps.allSatisfy { $0.type == .FS })

        let calendars = try calRepo.fetchCalendars(projectId: project.id)
        #expect(calendars.count == 1)
        #expect(calendars[0].workingWeek.mon.count == 2)

        let resources = try resRepo.fetchResources(projectId: project.id)
        #expect(resources.count == 1)
    }

    @Test("Baseline alma, güncelleme ve temizleme çalışır")
    func baselineCaptureAndClear() throws {
        let db = try DatabaseManager(inMemory: true)
        let project = try ProjectTemplateFactory.seedStarterProject(in: db)
        let taskRepo = TaskRepository(db: db)
        let baseRepo = BaselineRepository(db: db)

        let tasks = try taskRepo.fetchTasks(projectId: project.id)
        let b0 = try baseRepo.captureBaseline(projectId: project.id, slotNumber: 0, name: "Ana Baseline", tasks: tasks)
        let bTasks = try baseRepo.fetchBaselineTasks(baselineId: b0.id)
        #expect(bTasks.count == tasks.count)

        try baseRepo.clearBaseline(projectId: project.id, slotNumber: 0)
        #expect(try baseRepo.fetchBaselines(projectId: project.id).isEmpty)
    }

    @Test("Dosya tabanlı .mproj SQLite WAL snapshot dışa aktarımı geçerlidir")
    func fileBasedSnapshotRoundtrip() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let srcURL = tmpDir.appendingPathComponent("source.mproj")
        let dstURL = tmpDir.appendingPathComponent("exported.mproj")

        let db = try DatabaseManager(fileURL: srcURL)
        let project = try ProjectTemplateFactory.seedStarterProject(in: db, name: "Taşınabilir Proje")
        try db.exportSnapshot(to: dstURL)

        let reopened = try DatabaseManager(fileURL: dstURL)
        let fetched = try TaskRepository(db: reopened).fetchProject(id: project.id)
        #expect(fetched?.name == "Taşınabilir Proje")
    }
}
