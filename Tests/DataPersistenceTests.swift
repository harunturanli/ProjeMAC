import Foundation
import GRDB
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Veri Kaybı Regresyonları — Kaydet ve Yeniden Aç", .serialized)
@MainActor
struct DataPersistenceTests {

    @Test("Görev eklemeyi geri almak görevi dosyadan da siler")
    func undoAddIsPersisted() async throws {
        let vm = await makeViewModel()
        vm.addTask()
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.count == 4)
        let saved = try reopen(vm)
        #expect(saved.tasks.count == vm.tasks.count)
    }

    @Test("Görev silmeyi geri almak bağımlılık ve atamaları dosyaya geri yazar")
    func undoDeleteRestoresRelations() async throws {
        let vm = await makeViewModel()
        let taskId = vm.tasks[2].id
        vm.assignResource(resourceId: vm.resources[0].id, to: taskId)
        await settle(vm)
        #expect(try reopen(vm).assignments.count == 1)

        vm.selectedTaskId = taskId
        vm.deleteSelectedTask()
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        let saved = try reopen(vm)
        #expect(saved.tasks.count == 4)
        #expect(saved.dependencies.count == 2)
        #expect(saved.assignments.count == 1)
    }

    @Test("Özet görev silindikten sonra ekran ile dosya aynı kalır ve kayıt sürer")
    func deleteSummaryKeepsSaving() async throws {
        let vm = await makeViewModel()
        vm.selectedTaskId = vm.tasks[0].id
        vm.deleteSelectedTask()
        await settle(vm)
        #expect(vm.tasks.isEmpty)
        #expect(vm.dependencies.isEmpty)
        let afterDelete = try reopen(vm)
        #expect(afterDelete.tasks.map(\.id) == vm.tasks.map(\.id))

        vm.addTask()
        await settle(vm)
        let newId = try #require(vm.tasks.last?.id)
        let afterAdd = try reopen(vm)
        #expect(afterAdd.tasks.contains { $0.id == newId })
    }

    @Test("Hesaplama sürerken yapılan ikinci değişiklik korunur")
    func editDuringRescheduleIsKept() async throws {
        let vm = await makeViewModel()
        for i in 0..<1500 {
            vm.tasks.append(TaskItem(projectId: vm.project.id, name: "T\(i)", startDate: Fixture.monday, endDate: Fixture.monday))
        }
        await settle(vm)
        let id = vm.tasks[10].id
        var lost = 0
        for i in 0..<5 {
            vm.updateTaskName(id: id, name: "ad \(i)")
            try await Task.sleep(for: .milliseconds(3))
            vm.updateTaskField(id: id) { $0.notes = "not \(i)" }
            await settle(vm)
            if vm.tasks[10].notes != "not \(i)" { lost += 1 }
        }
        #expect(lost == 0)
    }

    @Test("XML içe aktarma projeyi değiştirir ve bağımlılıklarla atamaları kaydeder")
    func xmlImportReplacesProject() async throws {
        let vm = await makeViewModel()
        let source = Project(id: "x", name: "Köprü", startDate: Fixture.monday, defaultCalendarId: "c")
        let xml = MSPDIXMLExporter.exportXML(
            project: source,
            tasks: ["A", "B"].map { TaskItem(id: $0, projectId: "x", name: $0, startDate: Fixture.monday, endDate: Fixture.monday) },
            dependencies: [TaskDependency(projectId: "x", predecessorId: "A", successorId: "B")],
            resources: [ResourceItem(id: "R", projectId: "x", name: "R")],
            assignments: [ResourceAssignment(taskId: "A", resourceId: "R")]
        )
        try withTemporaryFile(Data(xml.utf8), ext: "xml") { url in
            try withOpenPanelReturning(url) { vm.importMSPDIXMLDialog() }
        }
        await settle(vm)
        #expect(vm.tasks.map(\.name) == ["A", "B"])
        #expect(vm.dependencies.count == 1)
        #expect(vm.assignments.count == 1)

        let saved = try reopen(vm)
        #expect(saved.tasks.map(\.name) == ["A", "B"])
        #expect(saved.dependencies.contains { $0.predecessorId == vm.tasks[0].id })
        #expect(saved.assignments.count == 1)
        #expect(vm.project.name == "Köprü")
        #expect(vm.project.startDate == Fixture.monday)
    }

    @Test("Özet görev silmeyi geri almak alt görevleri, bağları ve baseline'ı geri getirir")
    func undoDeleteSummaryRestoresSubtree() async throws {
        let vm = await makeViewModel()
        vm.captureBaseline0()
        let ids = vm.tasks.map(\.id)
        vm.selectedTaskId = ids[0]
        vm.deleteSelectedTask()
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        let saved = try reopen(vm)
        #expect(saved.tasks.map(\.id) == ids)
        #expect(saved.dependencies.count == 2)
        #expect(saved.baselineTasks.count == 4)

        vm.performRedo()
        await settle(vm)
        #expect(try reopen(vm).tasks.isEmpty)
    }

    @Test("İçe aktarmayı geri almak eski projeyi dosyada da geri getirir")
    func undoImportRestoresProject() async throws {
        let vm = await makeViewModel()
        let ids = vm.tasks.map(\.id)
        let oldName = vm.project.name
        let xml = MSPDIXMLExporter.exportXML(
            project: Project(name: "Köprü", startDate: Fixture.monday, defaultCalendarId: "c"),
            tasks: [TaskItem(id: "A", projectId: "x", name: "A", startDate: Fixture.monday, endDate: Fixture.monday)],
            dependencies: [], resources: [], assignments: []
        )
        try withTemporaryFile(Data(xml.utf8), ext: "xml") { url in
            try withOpenPanelReturning(url) { vm.importMSPDIXMLDialog() }
        }
        await settle(vm)
        #expect(try reopen(vm).tasks.map(\.name) == ["A"])
        vm.performUndo()
        await settle(vm)
        let saved = try reopen(vm)
        #expect(vm.project.name == oldName)
        #expect(saved.tasks.map(\.id) == ids)
        #expect(saved.dependencies.count == 2)
        #expect(vm.resources.count == 1)
    }

    @Test("CSV'den gelen bağımlılıklar dosyaya yazılır")
    func csvImportPersistsDependencies() async throws {
        let vm = await makeViewModel()
        try withTemporaryFile(Data("Ad;Süre;Öncüller\nX;1g;\nY;2g;1".utf8), ext: "csv") { url in
            try withOpenPanelReturning(url) { vm.importCSVDialog() }
        }
        await settle(vm)
        let saved = try reopen(vm)
        #expect(saved.tasks.count == 6)
        #expect(saved.dependencies.count == 3)
    }

    @Test("Aynı öncülün iki kez yazılması kaydı durdurmaz")
    func duplicatePredecessorStillSaves() async throws {
        let vm = await makeViewModel()
        vm.updatePredecessors(for: vm.tasks[3].id, text: "2, 2SS, 3")
        await settle(vm)
        #expect(vm.dependencies.count == 3)
        vm.updateTaskName(id: vm.tasks[1].id, name: "Sonraki")
        await settle(vm)
        let saved = try reopen(vm)
        #expect(saved.dependencies.count == 3)
        #expect(saved.tasks[1].name == "Sonraki")
    }

    @Test("Eklenen kaynak ve atama, önceki bir işlem geri alınınca kaybolmaz")
    func resourcesTakePartInUndo() async throws {
        let vm = await makeViewModel()
        vm.addResource(name: "Mühendis", type: .work, standardRate: 10, costPerUse: 0, maxUnits: 1)
        await settle(vm)
        vm.updateTaskName(id: vm.tasks[1].id, name: "Yeni ad")
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        #expect(vm.resources.count == 2)
        vm.performUndo()
        await settle(vm)
        #expect(vm.resources.count == 1)
    }

    @Test("Belge yalnızca kullanıcı değişikliğinde 'düzenlendi' olarak bildirilir")
    func reportsOnlyUserChanges() async {
        let vm = await makeViewModel()
        var reports = 0
        vm.onUserChange = { reports += 1 }
        vm.selectedTaskId = vm.tasks[2].id
        await settle(vm)
        #expect(reports == 0)
        vm.updateTaskName(id: vm.tasks[1].id, name: "Değişti")
        await settle(vm)
        #expect(reports == 1)
        vm.performUndo()
        await settle(vm)
        #expect(reports == 2)
        vm.captureBaseline0()
        #expect(reports == 3)
    }

    @Test("Tam okunamayan dosyanın üzerine eksik veri yazılmaz")
    func unreadableProjectIsNotOverwritten() async throws {
        let document = ProjectDocument()
        try document.database.write { db in
            try db.execute(sql: "ALTER TABLE dependencies RENAME COLUMN lag_minutes TO lag_broken")
        }
        let vm = ProjectViewModel(document: document)
        await settle(vm)
        vm.addTask()
        await settle(vm)
        #expect(try TaskRepository(db: document.database).fetchTasks(projectId: vm.project.id).count == 4)
    }
}
