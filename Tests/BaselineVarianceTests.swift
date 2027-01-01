import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 2 — Baseline Variance Testleri")
struct BaselineVarianceTests {

    private func utcEpoch(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = year; comps.month = month; comps.day = day; comps.hour = hour
        return Int64(cal.date(from: comps)!.timeIntervalSince1970)
    }

    @Test("Gecikme, erken bitiş ve maliyet sapması doğru hesaplanır")
    func varianceCalculation() {
        let calc = CalendarCalculator(workingWeek: .standard)
        let mon9 = utcEpoch(2026, 1, 5, 9)
        let tue18 = utcEpoch(2026, 1, 6, 18) // 2 iş günü
        let thu18 = utcEpoch(2026, 1, 8, 18) // 4 iş günü (2 gün gecikme)

        let baseline = BaselineTask(
            baselineId: "b0",
            taskId: "t1",
            startDate: mon9,
            endDate: tue18,
            durationMinutes: 960,
            cost: 5000.0
        )

        let currentTask = TaskItem(
            id: "t1",
            projectId: "p1",
            name: "Geciken Görev",
            durationMinutes: 1920,
            startDate: mon9,
            endDate: thu18,
            fixedCost: 7500.0
        )

        let variances = BaselineEngine.computeVariances(tasks: [currentTask], baselineTasks: [baseline], calendar: calc)
        let v = variances["t1"]
        #expect(v != nil)
        #expect(v?.startVarianceMinutes == 0)
        #expect(v?.finishVarianceMinutes == 960) // +2 iş günü gecikme
        #expect(v?.finishVarianceDays == 2.0)
        #expect(v?.durationVarianceMinutes == 960)
        #expect(v?.costVariance == 2500.0)
    }
}
