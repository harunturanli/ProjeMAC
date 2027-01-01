import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Kaynak Düzenleme", .serialized)
@MainActor
struct ResourceEditingTests {
    private func sample() async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.updateProjectSettings(name: "Kaynak", startDate: (DateText.parse("04.01", defaultYear: 2027) ?? 0) + 32_400, currencyCode: "TRY")
        vm.loadSampleProject()
        await settle(vm)
        return vm
    }

    @Test("Tutarlar Türkçe ve İngilizce yazımla okunur", arguments: [
        ("1500", 1500), ("1.500", 1500), ("1.500,50", 1500.5), ("1,500.50", 1500.5), ("1500,5", 1500.5), ("1500.5", 1500.5),
        ("12.50", 12.5), ("0.125", 0.125), ("1.234.567", 1_234_567), ("1.234.567,8", 1_234_567.8), ("₺ 750", 750), ("%50", 50), ("-3", -3)
    ] as [(String, Double)])
    func amounts(text: String, expected: Double) {
        #expect(NumberText.parse(text) == expected)
        #expect(NumberText.parse(NumberText.format(expected)) == (expected * 100).rounded() / 100 || text == "0.125")
    }

    @Test("Sayı olmayan tutarlar reddedilir", arguments: ["", "abc", "12a", "1.50.3", "1,2,3", "1.5,2,3", "--4", "."])
    func invalidAmounts(text: String) {
        #expect(NumberText.parse(text) == nil)
    }

    @Test("CSV'deki Türkçe maliyet yazımı doğru okunur")
    func csvCost() {
        let bundle = SpreadsheetIO.importTasks(
            fromCSV: "Görev;Süre;Öncül;Maliyet\nA;1g;;1.500,50\nB;1g;;2.000", projectId: "p", projectStart: Fixture.monday, hasHeader: true,
            mapping: SpreadsheetColumnMapping(nameColumn: 0, durationColumn: 1, predecessorsColumn: 2, fixedCostColumn: 3)
        )
        #expect(bundle.tasks.map(\.fixedCost) == [1500.5, 2000])
    }

    @Test("Kaynak değişikliği maliyete yansır, kaydedilir, atamaları korur ve geri alınır")
    func editResource() async throws {
        let vm = await sample()
        let asg = try #require(vm.assignments.first)
        let id = asg.resourceId
        let before = (vm.resources, vm.tasks.map(\.calculatedCost), vm.assignments.count)
        let cost = asg.plannedCost
        vm.updateResource(id: id) { $0.standardRate *= 2; $0.name = "  Yeni Ad  " }
        await settle(vm)
        #expect(vm.assignments.first { $0.id == asg.id }?.plannedCost == cost * 2)
        #expect(vm.assignments.count == before.2)
        let saved = try ResourceRepository(db: vm.document.database).fetchResources(projectId: vm.project.id)
        #expect(saved.first { $0.id == id }?.name == "Yeni Ad")
        vm.performUndo()
        await settle(vm)
        #expect(vm.resources == before.0 && vm.tasks.map(\.calculatedCost) == before.1)
    }

    @Test("Geçersiz ya da aynı kalan değerler hiçbir şeyi değiştirmez")
    func rejectedEdits() async {
        let vm = await sample()
        let before = vm.resources
        let id = before[0].id
        vm.updateResource(id: id) { $0.name = "   " }
        vm.updateResource(id: id) { $0.standardRate = -1 }
        vm.updateResource(id: id) { $0.maxUnits = 0 }
        vm.updateResource(id: id) { $0.name += " " }
        vm.setAssignmentUnits(id: vm.assignments[0].id, units: 0)
        vm.setAssignmentUnits(id: vm.assignments[0].id, units: vm.assignments[0].units)
        vm.deleteResource(id: "yok")
        await settle(vm)
        #expect(vm.resources == before)
        vm.performUndo() // örnek projeyi geri almalı
        await settle(vm)
        #expect(vm.tasks.isEmpty)
    }

    @Test("Atama yüzdesi çalışma ve maliyeti orantılar; malzemede miktar çarpılır; XML'de korunur")
    func assignmentUnits() async throws {
        let vm = await sample()
        let asg = vm.assignments[0]
        vm.setAssignmentUnits(id: asg.id, units: 0.125)
        vm.addResource(name: "Beton", type: .material, standardRate: 100, costPerUse: 50, maxUnits: 1)
        await settle(vm)
        let beton = try #require(vm.resources.last)
        vm.assignResource(resourceId: beton.id, to: asg.taskId)
        await settle(vm)
        vm.setAssignmentUnits(id: try #require(vm.assignments.last).id, units: 12)
        await settle(vm)
        #expect(vm.assignments[0].workMinutes == asg.workMinutes / 8)
        #expect(vm.assignments.last?.plannedCost == 1_250)
        #expect(try reopen(vm).assignments.first { $0.id == asg.id }?.units == 0.125)
        let xml = MSPDIXMLExporter.exportXML(
            project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies, resources: vm.resources, assignments: vm.assignments
        )
        #expect(try MSPDIXMLImporter.importXML(data: Data(xml.utf8)).assignments.map(\.units) == vm.assignments.map(\.units))
    }

    // MARK: Aşırı yük

    /// Fixture.monday 09:00'da başlayan işler: (gün kayması, gün sayısı, yüzde)
    private func overloads(_ works: [(Int, Int, Double)], capacity: Double = 1, type: ResourceType = .work) -> [ResourceOverload] {
        let calendar = CalendarCalculator()
        let tasks = works.enumerated().map { i, w in
            let start = Fixture.monday + Int64(w.0) * Fixture.day
            return TaskItem(id: "T\(i)", projectId: "p", name: "T\(i)", durationMinutes: w.1 * 480, startDate: start, endDate: calendar.addWorkingMinutes(w.1 * 480, to: start))
        }
        return ResourceLoadEngine.overloads(
            tasks: tasks, resources: [ResourceItem(id: "R", projectId: "p", name: "R", resourceType: type, maxUnits: capacity)],
            assignments: works.enumerated().map { ResourceAssignment(taskId: "T\($0)", resourceId: "R", units: $1.2) }, calendar: calendar
        )
    }

    @Test("Aşırı yük yalnızca çakışan günleri kapsar")
    func overloadPeriod() throws {
        let found = overloads([(0, 3, 1), (2, 2, 0.5)]) // Pzt-Çar, Çar-Per
        #expect(found.count == 1)
        let o = try #require(found.first)
        #expect(o.start == Fixture.monday + 2 * Fixture.day && o.end == o.start + 9 * 3_600)
        #expect(o.peakUnits == 1.5 && o.taskIds == ["T0", "T1"])
    }

    @Test("Art arda, kapasiteye sığan veya işgücü olmayan atamalar aşırı yük değildir")
    func noOverload() {
        #expect(overloads([(0, 1, 1), (1, 1, 1)]).isEmpty)
        #expect(overloads([(0, 2, 0.5), (0, 2, 0.5)]).isEmpty)
        #expect(overloads([(0, 2, 1), (0, 2, 1), (0, 2, 1)], capacity: 3).isEmpty)
        #expect(overloads([(0, 2, 5), (0, 2, 5)], type: .material).isEmpty)
        #expect(overloads([(0, 1, 0.1), (0, 1, 0.2), (0, 1, 0.7)]).isEmpty, "Kesir yuvarlaması")
    }

    @Test("Hafta sonuyla bölünen aşırı yük tek dönemdir, araya boş gün girerse iki dönem olur")
    func mergedPeriods() {
        #expect(overloads([(4, 2, 1), (4, 1, 1), (7, 1, 1)]).count == 1) // Cuma ve Pazartesi
        #expect(overloads([(0, 4, 1), (0, 1, 1), (2, 1, 1)]).count == 2)
        #expect(overloads([(0, 1, 1.5)]).first?.peakUnits == 1.5, "Tek görev de kapasiteyi aşabilir")
    }

    @Test("Uygulamada çakışan atama uyarı üretir, kapasite artınca kalkar")
    func overloadInApp() async throws {
        let vm = await sample()
        #expect(vm.overloads.isEmpty, "Örnek proje uyarısız başlamalı")
        let parallel = vm.tasks[5...6].map(\.id) // Veri modeli ve Arayüz tasarımı aynı gün başlar
        let first = try #require(vm.assignments.first { $0.taskId == parallel[0] })
        vm.assignResource(resourceId: first.resourceId, to: parallel[1])
        await settle(vm)
        #expect(vm.overloads.count == 1)
        let overload = try #require(vm.overloads.first)
        #expect(Set(overload.taskIds) == Set(parallel))
        #expect(vm.describe(overload).contains("%200"))
        vm.activeView = .resourceSheet
        vm.setCollapsed(true, id: vm.tasks[4].id)
        vm.showTasks(of: overload)
        #expect(vm.activeView == .gantt && vm.selectedTaskIds == Set(parallel) && !vm.tasks[4].isCollapsed)
        vm.updateResource(id: first.resourceId) { $0.maxUnits = 2 }
        await settle(vm)
        #expect(vm.overloads.isEmpty)
    }
}
