import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Kaynak Dengeleme", .serialized)
@MainActor
struct ResourceLevelingTests {
    private let calendar = CalendarCalculator()
    private let project = Project(id: "p", name: "P", startDate: Fixture.monday, defaultCalendarId: "c")

    private nonisolated func task(_ id: String, days: Int, _ change: (inout TaskItem) -> Void = { _ in }) -> TaskItem {
        var t = TaskItem(id: id, projectId: "p", name: id, durationMinutes: days * 480, startDate: Fixture.monday, endDate: Fixture.monday)
        change(&t)
        return t
    }
    private nonisolated func link(_ a: String, _ b: String, _ type: DependencyType = .FS) -> TaskDependency {
        TaskDependency(projectId: "p", predecessorId: a, successorId: b, type: type)
    }

    /// Dengeler ve sonucu yeniden çizelgeler. Atamalar: görev → (kaynak, yüzde)
    private nonisolated func level(
        _ tasks: [TaskItem], _ links: [TaskDependency] = [], _ use: [(String, String, Double)], capacity: [String: Double] = ["R": 1]
    ) async -> (result: LevelingResult, tasks: [TaskItem], left: [ResourceOverload], days: [String: Int64]) {
        let resources = capacity.keys.sorted().map { ResourceItem(id: $0, projectId: "p", name: $0, maxUnits: capacity[$0] ?? 1) }
        let asgs = use.map { ResourceAssignment(taskId: $0.0, resourceId: $0.1, units: $0.2) }
        let result = await ResourceLevelingEngine.level(
            project: project, tasks: tasks, dependencies: links, resources: resources, assignments: asgs, calendar: calendar
        )
        var moved = tasks
        for i in moved.indices { if let d = result.delays[moved[i].id] { moved[i].constraintType = .SNET; moved[i].constraintDate = d } }
        let done = await SchedulingEngine().schedule(project: project, tasks: moved, dependencies: links, calendar: calendar).tasks
        let left = ResourceLoadEngine.overloads(tasks: done, resources: resources, assignments: asgs, calendar: calendar)
        return (result, done, left, Dictionary(uniqueKeysWithValues: done.map { ($0.id, ($0.startDate - Fixture.monday) / Fixture.day) }))
    }

    @Test("Bolluğu olan görev bekler, kritik görev yerinde kalır ve proje uzamaz")
    func slackGivesWay() async {
        // B kritik: B → C. A'nın bolluğu var.
        let r = await level([task("A", days: 1), task("B", days: 2), task("C", days: 2)], [link("B", "C")], [("A", "R", 1), ("B", "R", 1)])
        #expect(r.left.isEmpty && r.days == ["A": 2, "B": 0, "C": 2])
        #expect(Set(r.result.delays.keys) == ["A"])
    }

    @Test("Hafta sonunu atlar, kapasiteye sığan görevleri birlikte bırakır")
    func capacityIsUsed() async {
        let names = ["A", "B", "C", "D", "E"]
        let r = await level(names.map { task($0, days: 4) }, [], names.map { ($0, "R", 1) }, capacity: ["R": 2])
        #expect(r.left.isEmpty)
        #expect(r.days.values.sorted() == [0, 0, 4, 4, 10], "4 iş günü: Pzt-Per, Cum-Çar, Per…")
    }

    @Test("Kaydırılan görevin ardılları ve diğer kaynaklar da çakışmasız kalır")
    func chainReaction() async {
        let r = await level(
            [task("A", days: 2), task("B", days: 2), task("B2", days: 3), task("X", days: 3)], [link("B", "B2")],
            [("A", "R", 1), ("B", "R", 1), ("B2", "Q", 1), ("X", "Q", 0.5)], capacity: ["R": 1, "Q": 1]
        )
        #expect(r.left.isEmpty && r.result.isComplete && r.result.unresolvedCount == 0)
        #expect((r.days["B2"] ?? 0) >= (r.days["B"] ?? 0) + 2)
    }

    @Test("Başlamış, elle planlanmış ve sabit tarihli görevlere dokunulmaz")
    func fixedTasks() async {
        let fixed: [TaskItem] = [
            task("M", days: 2) { $0.schedulingMode = .manual }, task("S", days: 2) { $0.percentComplete = 10 },
            task("D", days: 2) { $0.constraintType = .MSO; $0.constraintDate = Fixture.monday }
        ]
        for f in fixed {
            let r = await level([task("A", days: 2), f], [], [("A", "R", 1), (f.id, "R", 1)])
            #expect(r.left.isEmpty && r.days[f.id] == 0 && r.days["A"] == 2)
        }
        let none = await level(fixed, [], fixed.map { ($0.id, "R", 1) })
        #expect(none.result.delays.isEmpty && none.result.unresolvedCount > 0 && none.result.isComplete)
    }

    @Test("Çözülemeyen çakışma diğerlerini engellemez ve sonsuz döngü olmaz")
    func unresolvable() async {
        // T tek başına kapasiteyi aşıyor; P ile Q birlikte başlamak zorunda (SS)
        let r = await level(
            [task("T", days: 1), task("P", days: 2), task("Q", days: 2), task("A", days: 1), task("B", days: 1)], [link("P", "Q", .SS)],
            [("T", "R", 1.5), ("P", "S", 1), ("Q", "S", 1), ("A", "U", 1), ("B", "U", 1)], capacity: ["R": 1, "S": 1, "U": 1]
        )
        #expect(r.result.isComplete)
        #expect(!r.left.contains { $0.resourceId == "U" } && r.left.contains { $0.resourceId == "R" })
        #expect(r.days["Q"] == 2, "Ardıl beklerse SS bağı bozulmadan çözülür")
    }

    @Test("300 görevlik rastgele projede çakışma kalmaz, bağlar korunur ve süre kabul edilebilir", arguments: [8, 3])
    nonisolated func largeProject(people: Int) async {
        var seed: UInt64 = 42
        func random(_ n: Int) -> Int { seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407; return Int((seed >> 33) % UInt64(n)) }
        let tasks = (0..<300).map { i in task("T\(i)", days: 1 + random(5)) }
        var links: [TaskDependency] = []
        for i in 1..<300 where random(3) > 0 { links.append(link("T\(max(0, i - 1 - random(20)))", "T\(i)")) }
        let use = (0..<300).map { ("T\($0)", "R\(random(people))", [0.5, 1, 1][random(3)]) }
        let clock = ContinuousClock.now
        let r = await level(tasks, links, use, capacity: Dictionary(uniqueKeysWithValues: (0..<people).map { ("R\($0)", 1.0) }))
        let time = clock.duration(to: .now)
        #expect(r.result.isComplete && r.left.isEmpty)
        let byId = Dictionary(uniqueKeysWithValues: r.tasks.map { ($0.id, $0) })
        #expect(links.allSatisfy { byId[$0.successorId]!.startDate >= byId[$0.predecessorId]!.endDate })
        #expect(time < .seconds(5))
    }

    @Test("Uygulamada komut çakışmayı giderir, kaydeder, sonucu söyler ve tek adımda geri alınır")
    func command() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.loadSampleProject()
        await settle(vm)
        await vm.levelResources()
        #expect(vm.toastMessage == "Aşırı yük ya da izin çakışması yok.")
        let first = try #require(vm.assignments.first { $0.taskId == vm.tasks[5].id })
        vm.assignResource(resourceId: first.resourceId, to: vm.tasks[6].id)
        await settle(vm)
        let before = vm.tasks
        #expect(vm.overloads.count == 1)
        await vm.levelResources()
        #expect(vm.overloads.isEmpty && !vm.isLeveling)
        #expect(vm.toastMessage?.contains("kaydırıldı") == true && vm.toastMessage?.contains("Proje bitişi") == true)
        #expect(!vm.selectedTaskIds.isEmpty && vm.tasks.filter { vm.selectedTaskIds.contains($0.id) }.allSatisfy { $0.constraintType == .SNET })
        #expect(try reopen(vm).tasks.map(\.startDate) == vm.tasks.map(\.startDate))
        vm.performUndo()
        await settle(vm)
        #expect(vm.tasks == before && vm.overloads.count == 1)

        for id in [vm.tasks[5].id, vm.tasks[6].id] { vm.setPercentComplete(id: id, percent: 10) }
        await settle(vm)
        let fixed = vm.tasks
        await vm.levelResources()
        #expect(vm.tasks == fixed && vm.toastMessage?.contains("kaydırılamıyor") == true)
    }
}
