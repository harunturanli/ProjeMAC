import AppKit
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Yeni Proje")
@MainActor
struct NewProjectTests {
    @Test("Yeni belge görev, bağımlılık, kaynak ve atama içermez")
    func startsEmpty() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        #expect(vm.tasks.isEmpty && vm.dependencies.isEmpty)
        #expect(vm.resources.isEmpty && vm.assignments.isEmpty && vm.baselineTasks.isEmpty)
        #expect(vm.calendars.count == 1)
        #expect(vm.violations.isEmpty)
        #expect(try reopen(vm).tasks.isEmpty)
    }

    @Test("Boş projeye eklenen ilk görev 1 numarayla başlar, kaydedilir ve geri alınır")
    func firstTask() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.addTask()
        await settle(vm)
        #expect(vm.tasks.map(\.wbsCode) == ["1"])
        #expect(vm.tasks.first?.name == "Yeni Görev 1")
        #expect(vm.selectedTaskId == vm.tasks.first?.id)
        #expect(try reopen(vm).tasks.count == 1)
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.isEmpty)
    }

    @Test("Örnek proje istenince yüklenir, çizelgelenir, kaydedilir ve tek adımda geri alınır")
    func sample() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.addResource(name: "Benim Ekibim", type: .work, standardRate: 10, costPerUse: 0, maxUnits: 1)
        await settle(vm)
        vm.loadSampleProject()
        await settle(vm)

        #expect(vm.project.name == "Örnek Proje")
        #expect(vm.tasks.count == 12 && vm.assignments.count == 7)
        #expect(vm.tasks.first { $0.name == "Yayın" }?.wbsCode == "3.2")
        #expect(vm.violations.isEmpty)
        #expect(vm.resources.contains { $0.name == "Benim Ekibim" })
        #expect(vm.tasks.contains { $0.isCritical } && vm.tasks.contains { !$0.isCritical && $0.taskType == .task })
        #expect(vm.tasks.allSatisfy { $0.taskType == .milestone || $0.calculatedCost > 0 })
        let starts = Dictionary(uniqueKeysWithValues: vm.tasks.map { ($0.id, $0) })
        for d in vm.dependencies {
            #expect(try #require(starts[d.successorId]).startDate >= #require(starts[d.predecessorId]).endDate)
        }
        let saved = try reopen(vm)
        #expect(saved.tasks.count == 12 && saved.dependencies.count == vm.dependencies.count && saved.assignments.count == 7)

        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.isEmpty && vm.dependencies.isEmpty && vm.assignments.isEmpty)
        #expect(vm.resources.map(\.name) == ["Benim Ekibim"])
        #expect(vm.project.name == "Yeni Proje")
        #expect(try reopen(vm).tasks.isEmpty)
    }

    @Test("Görev varken örnek proje yüklenmez, verilen proje adı değişmez")
    func sampleNeverOverwrites() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.updateProjectSettings(name: "Köprü", startDate: vm.project.startDate, currencyCode: "EUR")
        vm.addTask()
        await settle(vm)
        vm.loadSampleProject()
        await settle(vm)
        #expect(vm.tasks.count == 1)

        vm.deleteSelectedTask()
        await settle(vm)
        vm.loadSampleProject()
        await settle(vm)
        #expect(vm.tasks.count == 12)
        #expect(vm.project.name == "Köprü" && vm.project.currencyCode == "EUR")
    }
}
