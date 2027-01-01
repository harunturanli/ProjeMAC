import Foundation

/// A period in which a resource is assigned more work than it has capacity for, or is on leave.
public struct ResourceOverload: Equatable, Identifiable, Sendable {
    public var id: String { "\(resourceId)|\(start)" }
    public let resourceId: String
    public var start: Int64
    public var end: Int64
    /// Highest load within the period; 1 = 100 %
    public var peakUnits: Double
    /// Tasks that take part in the overload, in row order
    public var taskIds: [String]
    public var isLeave = false
}

public enum ResourceLoadEngine {
    /// A period in which the same tasks of a resource run.
    struct Segment {
        let resourceId: String
        let start: Int64
        let end: Int64
        let tasks: [TaskItem]
        let units: Double
        let isOverloaded: Bool
        /// End of the leave the period falls into
        let leaveEnd: Int64?
    }

    /// The minute from which on a resource is away; nil when it is away all day.
    static func leaveStart(_ leave: CalendarException) -> Int? { leave.intervals?.compactMap(\.minutes).map(\.end).max() }

    /// The times a resource is away. After half a day of leave it is away from the given hour on.
    static func absences(_ leaves: [CalendarException]) -> [(start: Int64, end: Int64)] {
        leaves.filter { !$0.isWorking && $0.endDate >= $0.startDate }.flatMap { leave -> [(start: Int64, end: Int64)] in
            let first = leave.startDate - leave.startDate % 86_400
            let last = leave.endDate - leave.endDate % 86_400
            guard let until = leaveStart(leave) else { return [(first, last + 86_400)] }
            return stride(from: first, through: last, by: 86_400).map { ($0 + Int64(until * 60), $0 + 86_400) }
        }.sorted { $0.start < $1.start }
    }

    /// The load of all work resources that may be assigned more than they have capacity for.
    static func segments(
        tasks: [TaskItem], resources: [ResourceItem], assignments: [ResourceAssignment], calendar: CalendarCalculator,
        leaves: [String: [CalendarException]] = [:]
    ) -> [Segment] {
        let byId = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let byResource = Dictionary(grouping: assignments, by: \.resourceId)
        var result: [Segment] = []
        for resource in resources where resource.resourceType == .work {
            let limit = resource.maxUnits + 0.0001
            let loads = (byResource[resource.id] ?? []).compactMap { asg -> (task: TaskItem, units: Double)? in
                guard let task = byId[asg.taskId], task.taskType == .task, task.endDate > task.startDate else { return nil }
                return (task, asg.units)
            }
            let away = absences(leaves[resource.id] ?? [])
            guard !loads.isEmpty, !away.isEmpty || loads.reduce(0, { $0 + $1.units }) > limit else { continue }

            // The load only changes where a task or a leave begins or ends
            let edges = Set(loads.flatMap { [$0.task.startDate, $0.task.endDate] } + away.flatMap { [$0.start, $0.end] }).sorted()
            for (start, end) in zip(edges, edges.dropFirst()) {
                let active = loads.filter { $0.task.startDate <= start && $0.task.endDate >= end }
                // Nights and weekends neither begin nor end an overload
                guard calendar.workingMinutesBetween(start: start, end: end) > 0 else { continue }
                let units = active.reduce(0) { $0 + $1.units }
                let leaveEnd = away.filter { $0.start <= start && $0.end >= end }.map(\.end).max()
                result.append(Segment(
                    resourceId: resource.id, start: start, end: end, tasks: active.map(\.task), units: units,
                    isOverloaded: units > (leaveEnd == nil ? limit : 0), leaveEnd: leaveEnd
                ))
            }
        }
        return result
    }

    public static func overloads(
        tasks: [TaskItem], resources: [ResourceItem], assignments: [ResourceAssignment], calendar: CalendarCalculator,
        leaves: [String: [CalendarException]] = [:]
    ) -> [ResourceOverload] {
        let row = Dictionary(tasks.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [ResourceOverload] = []
        var continues = false
        for segment in segments(tasks: tasks, resources: resources, assignments: assignments, calendar: calendar, leaves: leaves) {
            guard segment.isOverloaded else {
                continues = false
                continue
            }
            var overload = ResourceOverload(
                resourceId: segment.resourceId, start: segment.start, end: segment.end, peakUnits: segment.units, taskIds: [],
                isLeave: segment.leaveEnd != nil
            )
            var ids = Set(segment.tasks.map(\.id))
            if continues, let last = result.last, last.resourceId == segment.resourceId, last.isLeave == overload.isLeave {
                overload.start = last.start
                overload.peakUnits = max(last.peakUnits, segment.units)
                ids.formUnion(last.taskIds)
                result.removeLast()
            }
            overload.taskIds = ids.sorted { (row[$0] ?? 0) < (row[$1] ?? 0) }
            result.append(overload)
            continues = true
        }
        return result
    }
}
