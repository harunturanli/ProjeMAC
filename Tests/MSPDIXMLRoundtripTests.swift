import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 4 — MSPDI XML, CSV ve MPXJ Sidecar Testleri")
struct MSPDIXMLRoundtripTests {

    @Test("MSPDI XML dışa ve içe aktarma roundtrip tüm görev, bağımlılık ve kaynakları korur")
    func xmlRoundtrip() throws {
        let start: Int64 = 1_767_603_600 // 2026-01-05 09:00 UTC
        let project = Project(id: "p1", name: "Köprü İnşaatı", startDate: start, defaultCalendarId: "c1", currencyCode: "TRY")

        let t1 = TaskItem(id: "T1", projectId: "p1", outlineLevel: 0, wbsCode: "1", name: "Temel Kazı", durationMinutes: 960, startDate: start, endDate: start + 172_800, percentComplete: 50, fixedCost: 2500)
        let t2 = TaskItem(id: "T2", projectId: "p1", outlineLevel: 0, wbsCode: "2", name: "Beton Döküm", durationMinutes: 480, startDate: start + 172_800, endDate: start + 259_200)
        let m1 = TaskItem(id: "M1", projectId: "p1", outlineLevel: 0, wbsCode: "3", name: "Kabul", taskType: .milestone, durationMinutes: 0, startDate: start + 259_200, endDate: start + 259_200)

        let deps = [
            TaskDependency(projectId: "p1", predecessorId: "T1", successorId: "T2", type: .FS, lagMinutes: 480),
            TaskDependency(projectId: "p1", predecessorId: "T2", successorId: "M1", type: .FS, lagMinutes: 0),
        ]
        let res = ResourceItem(id: "R1", projectId: "p1", name: "İnşaat Mühendisi", initials: "İM", standardRate: 1000, costPerUse: 500)
        let asg = ResourceAssignment(taskId: "T1", resourceId: "R1", units: 1.0, workMinutes: 960, plannedCost: 16500)

        let xmlString = MSPDIXMLExporter.exportXML(
            project: project,
            tasks: [t1, t2, m1],
            dependencies: deps,
            resources: [res],
            assignments: [asg]
        )

        let imported = try MSPDIXMLImporter.importXML(data: Data(xmlString.utf8))
        #expect(imported.project.name == "Köprü İnşaatı")
        #expect(imported.project.currencyCode == "TRY")
        #expect(imported.tasks.count == 3)
        #expect(imported.tasks[0].name == "Temel Kazı")
        #expect(imported.tasks[0].durationMinutes == 960)
        #expect(imported.tasks[2].taskType == .milestone)
        #expect(imported.dependencies.count == 2)
        #expect(imported.dependencies[0].type == .FS)
        #expect(imported.dependencies[0].lagMinutes == 480)
        #expect(imported.resources.count == 1)
        #expect(imported.resources[0].name == "İnşaat Mühendisi")
        #expect(imported.assignments.count == 1)
    }

    @Test("CSV sütun eşleştirme ve UTF-8 BOM dışa aktarma Türkçe karakterleri korur")
    func csvImportAndExport() {
        let csv = """
        Görev Adı;Süre;Öncüller;Maliyet
        Planlama;2g;;1500
        Geliştirme;5g;1FS+1g;4000
        Yayın;0g;2;0
        """
        let imported = SpreadsheetIO.importTasks(
            fromCSV: csv,
            projectId: "p1",
            projectStart: 1_767_603_600,
            hasHeader: true,
            mapping: SpreadsheetColumnMapping(nameColumn: 0, durationColumn: 1, predecessorsColumn: 2, fixedCostColumn: 3)
        )
        #expect(imported.tasks.count == 3)
        #expect(imported.tasks[1].name == "Geliştirme")
        #expect(imported.tasks[1].durationMinutes == 2400)
        #expect(imported.tasks[2].taskType == .milestone)
        #expect(imported.dependencies.count == 2)
        #expect(imported.dependencies[0].lagMinutes == 480)

        let project = Project(id: "p1", name: "CSV Test", startDate: 1_767_603_600, defaultCalendarId: "c1")
        let exported = SpreadsheetIO.exportCSV(project: project, tasks: imported.tasks, dependencies: imported.dependencies)
        // Starts with UTF-8 BOM (EF BB BF)
        #expect(exported.starts(with: [0xEF, 0xBB, 0xBF]))
    }

    @Test("MPXJSidecarBridge eksik binary durumunda açıklayıcı hata döndürür")
    func missingSidecarGracefulError() {
        let bridge = MPXJSidecarBridge(helperURL: URL(fileURLWithPath: "/nonexistent/mpxj-bridge"))
        #expect(bridge.isAvailable() == false)
        do {
            _ = try bridge.importMPP(fileURL: URL(fileURLWithPath: "/tmp/test.mpp"))
            Issue.record("Beklenen hata fırlatılmadı")
        } catch let err as MPXJBridgeError {
            #expect(err.errorDescription?.contains(".mpp") == true)
            #expect(err.errorDescription?.contains("/nonexistent") == false)
        } catch {
            Issue.record("Beklenmeyen hata türü: \(error)")
        }
    }
}
