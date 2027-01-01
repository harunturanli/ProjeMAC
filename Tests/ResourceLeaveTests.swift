import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Kişisel İzinler", .serialized)
@MainActor
struct ResourceLeaveTests {
    private let calendar = CalendarCalculator()
    private let project = Project(id: "p", name: "P", startDate: Fixture.monday, defaultCalendarId: "c")
    private var midnight: Int64 { Fixture.monday - 9 * 3_600 }

    /// Pazartesiden sayılan günlerde izin
    private func leave(_ first: Int, _ last: Int, until hour: Int? = nil) -> CalendarException {
        var ex = CalendarException(
            calendarId: "x", name: "İzin", startDate: midnight + Int64(first) * Fixture.day, endDate: midnight + Int64(last + 1) * Fixture.day - 1
        )
        ex.intervals = hour.map { [WorkingInterval(startMinute: 0, endMinute: $0 * 60)] }
        return ex
    }

    private func task(_ id: String, days: Int, _ change: (inout TaskItem) -> Void = { _ in }) -> TaskItem {
        var t = TaskItem(id: id, projectId: "p", name: id, durationMinutes: days * 480, startDate: Fixture.monday, endDate: Fixture.monday)
        change(&t)
        return t
    }

    private func run(_ tasks: [TaskItem], leaves: [CalendarException]) async -> (before: [ResourceOverload], after: [ResourceOverload], days: [Int64], result: LevelingResult) {
        let resources = [ResourceItem(id: "R", projectId: "p", name: "R"), ResourceItem(id: "Q", projectId: "p", name: "Q")]
        let asgs = tasks.map { ResourceAssignment(taskId: $0.id, resourceId: "R") }
        func schedule(_ t: [TaskItem]) async -> [TaskItem] {
            await SchedulingEngine().schedule(project: project, tasks: t, dependencies: [], calendar: calendar).tasks
        }
        func check(_ t: [TaskItem]) -> [ResourceOverload] {
            ResourceLoadEngine.overloads(tasks: t, resources: resources, assignments: asgs, calendar: calendar, leaves: ["R": leaves])
        }
        let first = await schedule(tasks)
        let result = await ResourceLevelingEngine.level(
            project: project, tasks: tasks, dependencies: [], resources: resources, assignments: asgs, calendar: calendar, leaves: ["R": leaves]
        )
        var moved = tasks
        for i in moved.indices { if let d = result.delays[moved[i].id] { moved[i].constraintType = .SNET; moved[i].constraintDate = d } }
        let done = await schedule(moved)
        return (check(first), check(done), done.map { ($0.startDate - midnight) / Fixture.day }, result)
    }

    @Test("İzne denk gelen görev uyarılır ve izin sonrasına ertelenir")
    func waitsForReturn() async throws {
        let r = await run([task("A", days: 3)], leaves: [leave(1, 2)]) // Salı-Çarşamba
        let conflict = try #require(r.before.first)
        #expect(r.before.count == 1 && conflict.isLeave && conflict.taskIds == ["A"])
        #expect(conflict.start >= midnight + Fixture.day && conflict.end <= midnight + 3 * Fixture.day)
        #expect(r.after.isEmpty && r.days == [3] && r.result.unresolvedCount == 0)
    }

    @Test("İzinden önce biten, hafta sonuna denk gelen ve başka kaynağın izni çakışma değildir")
    func noConflict() async {
        for leaves in [[leave(3, 4)], [leave(5, 6)]] {
            let r = await run([task("A", days: leaves[0].startDate > midnight + 4 * Fixture.day ? 7 : 3)], leaves: leaves)
            #expect(r.before.isEmpty && r.result.delays.isEmpty && r.days == [0])
        }
    }

    @Test("Kısa görev izinden önceki boşluğa, uzun görev sonrasına yerleşir; aşırı yük de giderilir")
    func fillsGaps() async {
        let r = await run([task("Uzun", days: 4), task("Kısa", days: 2)], leaves: [leave(2, 3)])
        #expect(r.before.contains { $0.isLeave } && r.before.contains { !$0.isLeave })
        #expect(r.after.isEmpty)
        #expect(r.days == [4, 0])
    }

    @Test("Yarım gün izinde sabah çalışılır, öğleden sonraki iş ertelenir")
    func halfDay() async {
        let morning = await run([task("A", days: 0) { $0.durationMinutes = 180 }], leaves: [leave(0, 0, until: 13)])
        #expect(morning.before.isEmpty)
        let full = await run([task("A", days: 1)], leaves: [leave(0, 0, until: 13)])
        #expect(full.before.count == 1 && full.after.isEmpty && full.days == [1])
    }

    @Test("Başlamış görev izne denk gelse de yerinde kalır ve bildirilir")
    func startedTask() async {
        let r = await run([task("A", days: 3) { $0.percentComplete = 20 }, task("B", days: 1)], leaves: [leave(1, 1)])
        #expect(r.days == [0, 3] && r.after.count == 1 && r.after[0].taskIds == ["A"] && r.result.isComplete)
    }

    @Test("İzinler dosyada saklanır, proje takvimini değiştirmez, geri alınır ve kaynakla birlikte silinir")
    func storage() async throws {
        let document = ProjectDocument()
        let vm = ProjectViewModel(document: document)
        await settle(vm)
        vm.loadSampleProject()
        vm.loadTurkeyHolidays()
        await settle(vm)
        let resource = try #require(vm.resources.first { r in vm.assignments.contains { $0.resourceId == r.id } })
        let used = Set(vm.assignments.filter { $0.resourceId == resource.id }.map(\.taskId))
        let target = try #require(vm.tasks.first { used.contains($0.id) && $0.percentComplete == 0 })
        var draft = SpecialDayDraft(day: target.startDate - target.startDate % 86_400, name: "Yıllık izin")
        draft.workUntil = 13 * 60
        let tasks = vm.tasks
        vm.updateLeaves(of: resource.id, [draft.exception(calendarId: "")])
        await settle(vm)
        #expect(vm.tasks.map(\.startDate) == tasks.map(\.startDate), "İzin tek başına çizelgeyi değiştirmez")
        #expect(vm.overloads.contains { $0.isLeave && $0.taskIds.contains(target.id) })
        let text = vm.overloads.first { $0.isLeave }.map(vm.describe) ?? ""
        #expect(text.hasPrefix("\(DateText.format(target.startDate)): izinli"), "Tek günlük izin tek gün görünmeli: \(text)")
        #expect(vm.calendarExceptions.count == 134 && vm.activeCalendar?.isBaseCalendar == true)

        let again = ProjectViewModel(document: document)
        #expect(again.leaves(of: resource.id) == vm.leaves(of: resource.id) && again.leaves(of: resource.id).count == 1)
        #expect(again.calendarExceptions.count == 134 && again.activeCalendar?.id == vm.activeCalendar?.id)

        await vm.levelResources()
        #expect(vm.overloads.isEmpty)
        #expect((vm.tasks.first { $0.id == target.id }?.startDate ?? 0) > target.startDate)
        vm.performUndo()
        await settle(vm)
        #expect(vm.overloads.contains { $0.isLeave })

        vm.updateLeaves(of: resource.id, vm.leaves(of: resource.id)) // değişiklik yok
        vm.deleteResource(id: resource.id)
        await settle(vm)
        let repo = CalendarRepository(db: document.database)
        #expect(try repo.fetchCalendars(projectId: vm.project.id).count == 1 && vm.resourceLeaves.isEmpty)
        vm.performUndo()
        await settle(vm)
        #expect(vm.leaves(of: resource.id).count == 1)
        #expect(try repo.fetchCalendars(projectId: vm.project.id).count == 2)
        vm.performUndo()
        await settle(vm)
        #expect(vm.leaves(of: resource.id).isEmpty && vm.overloads.isEmpty && vm.calendarExceptions.count == 134)
    }
}
