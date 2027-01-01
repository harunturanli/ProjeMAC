import Foundation

public struct TaskVariance: Identifiable, Sendable, Equatable {
    public var id: String { taskId }
    public let taskId: String
    public let startVarianceMinutes: Int
    public let finishVarianceMinutes: Int
    public let durationVarianceMinutes: Int
    public let costVariance: Double

    public var startVarianceDays: Double { Double(startVarianceMinutes) / 480.0 }
    public var finishVarianceDays: Double { Double(finishVarianceMinutes) / 480.0 }

    public init(
        taskId: String,
        startVarianceMinutes: Int,
        finishVarianceMinutes: Int,
        durationVarianceMinutes: Int,
        costVariance: Double
    ) {
        self.taskId = taskId
        self.startVarianceMinutes = startVarianceMinutes
        self.finishVarianceMinutes = finishVarianceMinutes
        self.durationVarianceMinutes = durationVarianceMinutes
        self.costVariance = costVariance
    }
}

public enum BaselineEngine {
    /// Computes schedule & cost variance for every task present in the given baseline snapshot.
    /// Positive finishVarianceMinutes = delayed; Negative = ahead of schedule.
    public static func computeVariances(
        tasks: [TaskItem],
        baselineTasks: [BaselineTask],
        calendar: CalendarCalculator
    ) -> [String: TaskVariance] {
        let baseMap = Dictionary(uniqueKeysWithValues: baselineTasks.map { ($0.taskId, $0) })
        var out: [String: TaskVariance] = [:]

        for task in tasks {
            guard let bt = baseMap[task.id] else { continue }
            let startVar = calendar.workingMinutesBetween(start: bt.startDate, end: task.startDate)
            let finishVar = calendar.workingMinutesBetween(start: bt.endDate, end: task.endDate)
            let durVar = task.durationMinutes - bt.durationMinutes
            let currentCost = task.fixedCost + task.calculatedCost
            let costVar = currentCost - bt.cost

            out[task.id] = TaskVariance(
                taskId: task.id,
                startVarianceMinutes: startVar,
                finishVarianceMinutes: finishVar,
                durationVarianceMinutes: durVar,
                costVariance: costVar
            )
        }
        return out
    }
}
