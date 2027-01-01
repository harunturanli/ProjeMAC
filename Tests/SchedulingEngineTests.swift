import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 2 — SchedulingEngine (CPM, Bağımlılıklar, Çakışma, Performans)")
struct SchedulingEngineTests {

    private func utcEpoch(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = year; comps.month = month; comps.day = day; comps.hour = hour
        return Int64(cal.date(from: comps)!.timeIntervalSince1970)
    }

    @Test("Kritik yol, Total Slack ve Free Slack doğru hesaplanır")
    func criticalPathAndSlackCalculation() async {
        // Pazartesi 2026-01-05 09:00
        let start = utcEpoch(2026, 1, 5, 9)
        let project = Project(id: "p1", name: "CPM Test", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        // A (2g) -> B (4g) -> D (1g)  [Toplam 7g — KRİTİK YOL]
        // A (2g) -> C (1g) -> D (1g)  [Toplam 4g — C'nin 3g = 1440 dk bolluğu olmalı]
        let tA = TaskItem(id: "A", projectId: "p1", name: "A", durationMinutes: 960, startDate: start, endDate: start)
        let tB = TaskItem(id: "B", projectId: "p1", name: "B", durationMinutes: 1920, startDate: start, endDate: start)
        let tC = TaskItem(id: "C", projectId: "p1", name: "C", durationMinutes: 480, startDate: start, endDate: start)
        let tD = TaskItem(id: "D", projectId: "p1", name: "D", durationMinutes: 480, startDate: start, endDate: start)

        let deps = [
            TaskDependency(projectId: "p1", predecessorId: "A", successorId: "B", type: .FS),
            TaskDependency(projectId: "p1", predecessorId: "A", successorId: "C", type: .FS),
            TaskDependency(projectId: "p1", predecessorId: "B", successorId: "D", type: .FS),
            TaskDependency(projectId: "p1", predecessorId: "C", successorId: "D", type: .FS),
        ]

        let engine = SchedulingEngine()
        let res = await engine.schedule(project: project, tasks: [tA, tB, tC, tD], dependencies: deps, calendar: calc)
        #expect(res.violations.isEmpty)

        let map = Dictionary(uniqueKeysWithValues: res.tasks.map { ($0.id, $0) })
        #expect(map["A"]?.isCritical == true)
        #expect(map["B"]?.isCritical == true)
        #expect(map["D"]?.isCritical == true)
        #expect(map["C"]?.isCritical == false)
        #expect(map["C"]?.totalSlackMinutes == 1440) // 3 iş günü bolluk
        #expect(map["C"]?.freeSlackMinutes == 1440)
    }

    @Test("FS, SS, FF, SF bağımlılık türleri ile Lag ve Lead doğru çalışır")
    func dependencyTypesAndLagLead() async {
        let start = utcEpoch(2026, 1, 5, 9) // Pazartesi
        let project = Project(id: "p1", name: "Dep Test", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        let t1 = TaskItem(id: "T1", projectId: "p1", name: "T1", durationMinutes: 1440, startDate: start, endDate: start) // 3g (Pzt-Çar)
        let t2 = TaskItem(id: "T2", projectId: "p1", name: "T2-SS+1g", durationMinutes: 480, startDate: start, endDate: start)
        let t3 = TaskItem(id: "T3", projectId: "p1", name: "T3-FS-1g(Lead)", durationMinutes: 480, startDate: start, endDate: start)
        let t4 = TaskItem(id: "T4", projectId: "p1", name: "T4-FF", durationMinutes: 960, startDate: start, endDate: start)

        let deps = [
            TaskDependency(projectId: "p1", predecessorId: "T1", successorId: "T2", type: .SS, lagMinutes: 480),   // Salı 09:00
            TaskDependency(projectId: "p1", predecessorId: "T1", successorId: "T3", type: .FS, lagMinutes: -480),  // Çarşamba 09:00
            TaskDependency(projectId: "p1", predecessorId: "T1", successorId: "T4", type: .FF, lagMinutes: 0),     // Çarşamba 18:00 bitmeli -> Salı 09:00 başlar
        ]

        let res = await SchedulingEngine().schedule(project: project, tasks: [t1, t2, t3, t4], dependencies: deps, calendar: calc)
        let map = Dictionary(uniqueKeysWithValues: res.tasks.map { ($0.id, $0) })

        #expect(map["T2"]?.startDate == utcEpoch(2026, 1, 6, 9))
        #expect(map["T3"]?.startDate == utcEpoch(2026, 1, 7, 9))
        #expect(map["T4"]?.endDate == utcEpoch(2026, 1, 7, 18))
        #expect(map["T4"]?.startDate == utcEpoch(2026, 1, 6, 9))
    }

    @Test("Döngüsel bağımlılık (A -> B -> C -> A) yakalanır ve çözüm önerisi üretilir")
    func circularDependencyDetection() async {
        let start = utcEpoch(2026, 1, 5, 9)
        let project = Project(id: "p1", name: "Cycle Test", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        let tA = TaskItem(id: "A", projectId: "p1", name: "Görev A", durationMinutes: 480, startDate: start, endDate: start)
        let tB = TaskItem(id: "B", projectId: "p1", name: "Görev B", durationMinutes: 480, startDate: start, endDate: start)
        let tC = TaskItem(id: "C", projectId: "p1", name: "Görev C", durationMinutes: 480, startDate: start, endDate: start)

        let deps = [
            TaskDependency(projectId: "p1", predecessorId: "A", successorId: "B", type: .FS),
            TaskDependency(projectId: "p1", predecessorId: "B", successorId: "C", type: .FS),
            TaskDependency(projectId: "p1", predecessorId: "C", successorId: "A", type: .FS),
        ]

        let res = await SchedulingEngine().schedule(project: project, tasks: [tA, tB, tC], dependencies: deps, calendar: calc)
        #expect(res.violations.count == 1)
        #expect(res.violations[0].kind == .circularDependency)
        #expect(res.violations[0].resolutions.count == 3)
    }

    @Test("Özet görev tarih, süre, % tamamlanma ve maliyet yuvarlaması doğrudur")
    func summaryTaskRollup() async {
        let start = utcEpoch(2026, 1, 5, 9)
        let project = Project(id: "p1", name: "Rollup Test", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        let sum = TaskItem(id: "S", projectId: "p1", outlineLevel: 0, name: "Faz 1", taskType: .summary, durationMinutes: 0, startDate: start, endDate: start)
        let c1 = TaskItem(id: "C1", projectId: "p1", parentId: "S", outlineLevel: 1, name: "Alt 1", durationMinutes: 480, startDate: start, endDate: start, percentComplete: 100, fixedCost: 1000)
        let c2 = TaskItem(id: "C2", projectId: "p1", parentId: "S", outlineLevel: 1, name: "Alt 2", durationMinutes: 1440, startDate: start, endDate: start, percentComplete: 0, fixedCost: 3000)

        let deps = [TaskDependency(projectId: "p1", predecessorId: "C1", successorId: "C2", type: .FS)]
        let res = await SchedulingEngine().schedule(project: project, tasks: [sum, c1, c2], dependencies: deps, calendar: calc)
        let map = Dictionary(uniqueKeysWithValues: res.tasks.map { ($0.id, $0) })

        #expect(map["S"]?.durationMinutes == 1920)      // 1g + 3g = 4g
        #expect(map["S"]?.percentComplete == 25.0)      // (480*100 + 1440*0) / 1920 = 25%
        #expect(map["S"]?.calculatedCost == 4000.0)     // 1000 + 3000
        #expect(map["S"]?.wbsCode == "1")
        #expect(map["C1"]?.wbsCode == "1.1")
        #expect(map["C2"]?.wbsCode == "1.2")
    }

    @Test("2.000 görevlik proje CPM hesaplaması hızlı çalışır")
    func performanceBenchmark2000Tasks() async {
        let start = utcEpoch(2026, 1, 5, 9)
        let project = Project(id: "perf", name: "2000 Görev", startDate: start, defaultCalendarId: "c1")
        let calc = CalendarCalculator(workingWeek: .standard)

        var tasks: [TaskItem] = []
        var deps: [TaskDependency] = []
        tasks.reserveCapacity(2000)
        deps.reserveCapacity(2000)

        // 40 faz × 50 görev = 2000 görev (paralel faz içi zincirler)
        for p in 0..<40 {
            let phaseId = "P\(p)"
            tasks.append(TaskItem(id: phaseId, projectId: "perf", outlineLevel: 0, name: "Faz \(p)", taskType: .summary, durationMinutes: 0, startDate: start, endDate: start))
            for k in 1..<50 {
                let tid = "P\(p)_T\(k)"
                tasks.append(TaskItem(id: tid, projectId: "perf", parentId: phaseId, outlineLevel: 1, name: "Görev \(p)-\(k)", durationMinutes: 480, startDate: start, endDate: start))
                if k > 1 {
                    deps.append(TaskDependency(projectId: "perf", predecessorId: "P\(p)_T\(k-1)", successorId: tid, type: .FS))
                }
            }
        }

        let res = await SchedulingEngine().schedule(project: project, tasks: tasks, dependencies: deps, calendar: calc)
        #expect(res.tasks.count == 2000)
        #expect(res.violations.isEmpty)
        #expect(res.durationMs < 500.0) // Debug derlemede bile çok hızlı (Release'de < 50 ms)
    }
}
