import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Dashboard")
struct DashboardTests {
    private let project = Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c")
    private let calendar = CalendarCalculator()

    /// A task that fills whole days, 09:00–18:00, counted from Monday 2026-01-05.
    private func task(
        _ id: String, day: Int64, days: Int64 = 1, percent: Double = 0, parent: String? = nil, type: TaskType = .task, cost: Double = 0
    ) -> TaskItem {
        let start = Fixture.monday + day * Fixture.day
        return TaskItem(
            id: id, projectId: project.id, parentId: parent, outlineLevel: parent == nil ? 0 : 1, name: id, taskType: type,
            durationMinutes: type == .milestone ? 0 : Int(days) * 480, startDate: start,
            endDate: type == .milestone ? start : start + (days - 1) * Fixture.day + 9 * 3600,
            percentComplete: percent, fixedCost: cost
        )
    }

    private func summary(
        _ tasks: [TaskItem], resources: [ResourceItem] = [], assignments: [ResourceAssignment] = [], baseline: [BaselineTask] = [], now: Int64
    ) throws -> DashboardSummary {
        try #require(DashboardSummary(
            project: project, tasks: tasks, resources: resources, assignments: assignments, baselineTasks: baseline, calendar: calendar, now: now
        ))
    }

    /// 18:00 on the given day
    private func evening(_ day: Int64) -> Int64 { Fixture.monday + day * Fixture.day + 9 * 3600 }

    @Test("Görevsiz projede özet yoktur")
    func emptyProject() {
        #expect(DashboardSummary(
            project: project, tasks: [], resources: [], assignments: [], baselineTasks: [], calendar: calendar, now: Fixture.monday
        ) == nil)
    }

    @Test("Tamamlanma süreye göre ağırlıklıdır, beklenen değer bugüne kadarki çalışma süresinden gelir")
    func progress() throws {
        let s = try summary([task("a", day: 0, days: 1, percent: 100), task("b", day: 1, days: 3)], now: evening(1))
        #expect(s.percent == 25)
        #expect(abs(s.plannedPercent - 50) < 0.001)
        #expect(s.remainingDays == 2)
        #expect(s.curve.first?.scheduled == 0)
        #expect(s.curve.last?.scheduled == 100)
        #expect(zip(s.curve, s.curve.dropFirst()).allSatisfy { $0.scheduled <= $1.scheduled + 0.0001 })
    }

    @Test("Hafta sonu beklenen ilerlemeyi ve kalan süreyi değiştirmez")
    func weekend() throws {
        let tasks = [task("a", day: 4), task("b", day: 7)]
        let friday = try summary(tasks, now: evening(4)), sunday = try summary(tasks, now: evening(6))
        #expect(friday.plannedPercent == 50 && sunday.plannedPercent == 50)
        #expect(friday.remainingDays == 1 && sunday.remainingDays == 1)
    }

    @Test("Bitmemiş tek iş varken %100 gösterilmez")
    func neverRoundsUpToDone() throws {
        let s = try summary([task("a", day: 0, days: 400, percent: 100), task("b", day: 0, percent: 0)], now: evening(0))
        #expect(s.percent == 99)
        #expect(try summary([task("a", day: 0, percent: 100)], now: evening(0)).percent == 100)
    }

    @Test("Durumlar: bugün biten iş gecikmiş sayılmaz, dün bitmesi gereken sayılır")
    func statuses() throws {
        let s = try summary([
            task("biten", day: 0, percent: 100), task("geciken", day: 0, percent: 40), task("bugün", day: 1, percent: 40),
            task("gelecek", day: 3), task("faz", day: 0, type: .summary)
        ], now: evening(1) + 3600)
        #expect(s.counts == [.done: 1, .late: 1, .active: 1, .notStarted: 1])
        #expect(s.taskCount == 4)
        #expect(s.lateTasks.map(\.id) == ["geciken"])
        #expect(s.lateTasks.first?.days == 1)
    }

    @Test("Başlaması gereken iş uyarılır, geciken işler önce gelir")
    func missedStart() throws {
        let s = try summary([task("başlamadı", day: 0, days: 10), task("geciken", day: 1)], now: evening(3))
        #expect(s.lateTasks.map(\.id) == ["geciken", "başlamadı"])
        #expect(s.lateTasks.map(\.isStartMissed) == [false, true])
    }

    @Test("Baseline varsa beklenen değer, bitiş ve maliyet ona göre karşılaştırılır")
    func baseline() throws {
        let original = task("a", day: 0, days: 2, cost: 100)
        let base = BaselineTask(baselineId: "b", taskId: "a", startDate: original.startDate, endDate: original.endDate, durationMinutes: 960, cost: 100)
        let s = try summary([task("a", day: 2, days: 2, cost: 150)], baseline: [base], now: evening(1))
        #expect(s.plannedPercent == 100)
        #expect(s.finishVarianceMinutes == 960)
        #expect(s.costVariance == 50)
        #expect(s.curve.last?.baseline == 100)
        #expect(try summary([original], now: evening(1)).costVariance == nil)
    }

    @Test("Aşamalar ve maliyetler üst düzey özet görevlerden gelir, kalan maliyet ayrı gösterilir")
    func phases() throws {
        var first = task("F1", day: 0, days: 2, percent: 50, type: .summary), second = task("F2", day: 2, type: .summary)
        first.calculatedCost = 100
        second.calculatedCost = 300
        let s = try summary([
            first, task("a", day: 0, parent: "F1", cost: 100), second, task("b", day: 2, parent: "F2", cost: 300), task("tek", day: 3, cost: 50)
        ], now: evening(1))
        #expect(s.phases.map(\.id) == ["F1", "F2"])
        #expect(s.phases.map(\.lateTasks) == [1, 0])
        #expect(s.cost == 450)
        #expect(s.costShares.map(\.cost) == [300, 100, 50])
        #expect(s.costShares.last?.name == "Diğer görevler")
    }

    @Test("Tek bir kök görev varsa aşamalar onun altından alınır")
    func singleRoot() throws {
        var inner = task("F1", day: 0, parent: "kök", type: .summary)
        inner.outlineLevel = 1
        let s = try summary([task("kök", day: 0, type: .summary), inner, task("a", day: 0, parent: "F1")], now: evening(0))
        #expect(s.phases.map(\.id) == ["F1"])
    }

    @Test("İş yükü tamamlanan ve toplam saati ayırır, malzemeyi saymaz")
    func workload() throws {
        let person = ResourceItem(id: "r", projectId: project.id, name: "Kişi", resourceType: .work)
        let material = ResourceItem(id: "m", projectId: project.id, name: "Kablo", resourceType: .material)
        let s = try summary(
            [task("a", day: 0, percent: 50)], resources: [person, material],
            assignments: [
                ResourceAssignment(taskId: "a", resourceId: "r", units: 1, workMinutes: 480),
                ResourceAssignment(taskId: "a", resourceId: "m", units: 5, workMinutes: 0)
            ], now: evening(0)
        )
        #expect(s.workloads.map(\.id) == ["r"])
        #expect(s.workloads.first?.doneMinutes == 240)
        #expect(s.workloads.first?.totalMinutes == 480)
    }

    @Test("Uzun kilometre taşı listesinde sıradaki taşın çevresi gösterilir")
    func milestoneWindow() throws {
        let stones = (0..<10).map { task("m\($0)", day: Int64($0), percent: $0 < 5 ? 100 : 0, type: .milestone) }
        let s = try summary(stones, now: evening(4))
        #expect(s.milestoneWindow(4).map(\.id) == ["m4", "m5", "m6", "m7"])
        #expect(s.milestoneWindow(20).count == 10)
        #expect(s.percent == 50)
        #expect(try summary(stones.map { var t = $0; t.percentComplete = 100; return t }, now: evening(9)).milestoneWindow(4).map(\.id) == ["m6", "m7", "m8", "m9"])
    }

    @Test("2.000 görevde özet hızlı hesaplanır")
    func performance() throws {
        let tasks = (0..<2_000).map { task("t\($0)", day: Int64($0 % 700), days: 3, percent: Double($0 % 101)) }
        let time = try ContinuousClock().measure { _ = try summary(tasks, now: evening(300)) }
        print("dashboard 2000:", time)
        #expect(time < .seconds(1))
    }

    @Test("Saat dilimi: kullanıcının saati görev tarihleriyle aynı biçimdedir")
    func localTime() throws {
        let zone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        #expect(DashboardSummary.currentTime(Date(timeIntervalSince1970: 1_000_000_000), timeZone: zone) == 1_000_000_000 + 10_800)
    }

    @MainActor
    @Test("Bir görünüm veya görev istendiğinde Dashboard kapanır")
    func leavingTheDashboard() async throws {
        let vm = await makeViewModel()
        vm.selectedRibbonTab = .dashboard
        #expect(vm.showsDashboard)
        #expect(vm.dashboardSummary(now: Fixture.monday) != nil)
        vm.activeView = .resourceSheet
        #expect(!vm.showsDashboard)

        vm.setAllCollapsed(true)
        vm.selectedRibbonTab = .dashboard
        let id = try #require(vm.tasks.last?.id)
        vm.showTask(id)
        #expect(!vm.showsDashboard)
        #expect(vm.activeView == .gantt)
        #expect(vm.selectedTaskId == id)
        #expect(vm.visibleTasks.contains { $0.id == id })
    }
}
