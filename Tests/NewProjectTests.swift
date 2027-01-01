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

        #expect(vm.project.name == "ERP Geçişi ve Ofis Taşınması")
        #expect(vm.tasks.count == 46 && vm.dependencies.count == 44 && vm.assignments.count == 19)
        #expect(vm.tasks.first { $0.name == "Proje kapanışı" }?.wbsCode == "7.7")
        #expect(vm.violations.isEmpty)
        #expect(vm.resources.contains { $0.name == "Benim Ekibim" })
        #expect(vm.tasks.contains { $0.isCritical } && vm.tasks.contains { !$0.isCritical && $0.taskType == .task })
        #expect(Set(vm.tasks.map(\.constraintType)) == Set(ConstraintType.allCases) && Set(vm.dependencies.map(\.type)).count == 4)
        #expect(!vm.calendarExceptions.isEmpty)
        let saved = try reopen(vm)
        #expect(saved.tasks.count == 46 && saved.dependencies.count == 44 && saved.assignments.count == 19)

        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks.isEmpty && vm.dependencies.isEmpty && vm.assignments.isEmpty)
        #expect(vm.resources.map(\.name) == ["Benim Ekibim"])
        #expect(vm.project.name == "Yeni Proje" && vm.calendarExceptions.isEmpty)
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
        #expect(vm.tasks.count == 46)
        #expect(vm.project.name == "Köprü" && vm.project.currencyCode == "EUR")
    }

    @Test("Örnek proje hangi gün başlarsa başlasın uyarısız çizelgelenir")
    func sampleFitsAnyStart() throws {
        let calendar = WorkCalendar(projectId: "p", name: "TR")
        let json = try Data(contentsOf: #require(Bundle.module.url(forResource: "TurkeyHolidays", withExtension: "json")))
        let holidays = try CalendarCalculator.loadTurkeyHolidays(from: json, calendarId: calendar.id)
        for exceptions in [holidays, []] {
            let calculator = CalendarCalculator(workingWeek: .standard, exceptions: exceptions)
            for day in stride(from: 0, to: 3 * 365, by: 11) {
                let start = calculator.nextWorkingStart(from: Fixture.monday + Int64(day) * Fixture.day)
                let sample = SampleProject(projectId: "p", startDate: start, calendar: calculator)
                let result = SchedulingEngine.compute(
                    project: Project(id: "p", name: "P", startDate: start, defaultCalendarId: calendar.id),
                    tasks: sample.tasks, dependencies: sample.dependencies, calendar: calculator
                )
                #expect(result.violations.isEmpty, "\(DateText.format(start)): \(result.violations.map(\.message))")
            }
        }
    }
}
