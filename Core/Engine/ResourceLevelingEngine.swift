import Foundation

public struct LevelingResult: Sendable {
    /// New earliest start of every task that has to wait
    public var delays: [String: Int64] = [:]
    /// Periods that stay overloaded because none of their tasks may be moved
    public var unresolvedCount = 0
    /// False when no solution was found within the step limit; `delays` is empty then.
    public var isComplete = true
}

/// Removes overloads by letting tasks wait until their resource is free.
public enum ResourceLevelingEngine {
    /// Started, manually planned and date-bound tasks stay where they are.
    public static func isMovable(_ task: TaskItem) -> Bool {
        task.taskType == .task && task.schedulingMode == .auto && task.percentComplete == 0
            && (task.constraintType == .ASAP || task.constraintType == .SNET)
    }

    public static func level(
        project: Project, tasks input: [TaskItem], dependencies: [TaskDependency], resources: [ResourceItem],
        assignments: [ResourceAssignment], calendar: CalendarCalculator,
        leaves: [String: [CalendarException]] = [:]
    ) async -> LevelingResult {
        let scheduler = SchedulingEngine()
        func schedule(_ tasks: [TaskItem]) async -> [TaskItem] {
            await scheduler.schedule(project: project, tasks: tasks, dependencies: dependencies, calendar: calendar).tasks
        }
        var tasks = await schedule(input)
        var result = LevelingResult()

        // Who has to start first to keep the finish date goes first. The order stays fixed, so that
        // two tasks cannot keep overtaking each other.
        let latestStart = tasks.map { calendar.addWorkingMinutes($0.totalSlackMinutes, to: $0.startDate) }
        let order = tasks.indices.sorted {
            (latestStart[$0], tasks[$0].startDate, $0) < (latestStart[$1], tasks[$1].startDate, $1)
        }
        let priority = Dictionary(uniqueKeysWithValues: order.enumerated().map { (tasks[$1].id, $0) })
        let followers = allFollowers(dependencies)

        func delay(_ starts: [String: Int64]) async {
            for i in tasks.indices {
                guard let start = starts[tasks[i].id] else { continue }
                tasks[i].constraintType = .SNET
                tasks[i].constraintDate = start
                result.delays[tasks[i].id] = start
            }
            tasks = await schedule(tasks)
        }

        // One placement solves nearly everything; the loop below clears up what the real schedule
        // does differently, such as fixed tasks pushed by a task they depend on.
        await delay(placement(
            of: tasks, priority: priority, dependencies: dependencies, resources: resources, assignments: assignments, calendar: calendar,
            leaves: leaves
        ))

        for _ in 0..<500 {
            let overloaded = ResourceLoadEngine.segments(tasks: tasks, resources: resources, assignments: assignments, calendar: calendar, leaves: leaves)
                .filter(\.isOverloaded)
            var unresolved = 0
            var handled = Set<String>()
            var waiting: [String: Int64] = [:]
            for segment in overloaded.sorted(by: { ($0.start, $0.resourceId) < ($1.start, $1.resourceId) }) {
                let candidate = segment.tasks
                    .filter { task in
                        // During a leave every task has to go, otherwise only one of several;
                        // a task that follows it would just move along
                        isMovable(task) && (segment.leaveEnd != nil || segment.tasks.count > 1 && !segment.tasks.contains { followers[task.id]?.contains($0.id) == true })
                    }
                    .max { (priority[$0.id] ?? 0) < (priority[$1.id] ?? 0) }
                guard let candidate else {
                    unresolved += 1
                    continue
                }
                // Later periods of this resource depend on what happens here
                guard handled.insert(segment.resourceId).inserted, waiting[candidate.id] == nil,
                      let free = segment.leaveEnd ?? segment.tasks.filter({ $0.id != candidate.id }).map(\.endDate).min() else { continue }
                waiting[candidate.id] = calendar.nextWorkingStart(from: free)
            }
            if waiting.isEmpty {
                result.unresolvedCount = unresolved
                return result
            }
            await delay(waiting)
        }
        return LevelingResult(isComplete: false)
    }

    private struct Load { var start: Int64; var end: Int64; var units: Double }

    /// Puts one task after the other at the first time its links allow and its resources are free.
    /// Returns the start of those that have to wait for a resource.
    private static func placement(
        of tasks: [TaskItem], priority: [String: Int], dependencies: [TaskDependency], resources: [ResourceItem],
        assignments: [ResourceAssignment], calendar: CalendarCalculator,
        leaves: [String: [CalendarException]]
    ) -> [String: Int64] {
        let capacity = Dictionary(
            resources.filter { $0.resourceType == .work }.map { ($0.id, $0.maxUnits + 0.0001) }, uniquingKeysWith: { first, _ in first }
        )
        let needs = Dictionary(grouping: assignments.filter { capacity[$0.resourceId] != nil }, by: \.taskId)
        let index = Dictionary(tasks.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        let incoming = Dictionary(grouping: dependencies.filter { index[$0.predecessorId] != nil && index[$0.successorId] != nil }, by: \.successorId)
        let outgoing = Dictionary(grouping: incoming.values.joined(), by: \.predecessorId)
        let absences = leaves.mapValues(ResourceLoadEngine.absences)
        var openLinks = tasks.map { incoming[$0.id]?.count ?? 0 }

        var start = tasks.map(\.startDate)
        var end = tasks.map(\.endDate)
        var loads: [String: [Load]] = [:]
        func occupy(_ i: Int) {
            guard tasks[i].taskType == .task, end[i] > start[i] else { return }
            for need in needs[tasks[i].id] ?? [] { loads[need.resourceId, default: []].append(Load(start: start[i], end: end[i], units: need.units)) }
        }
        // The others plan around what cannot be moved
        for i in tasks.indices where !isMovable(tasks[i]) { occupy(i) }

        /// Nil when the task fits at `from`, else the next time worth trying.
        func conflict(_ i: Int, from: Int64, to: Int64) -> Int64? {
            for need in needs[tasks[i].id] ?? [] {
                if let away = absences[need.resourceId]?.first(where: {
                    $0.start < to && $0.end > from
                        && calendar.workingMinutesBetween(start: max($0.start, from), end: min($0.end, to)) > 0
                }) { return away.end }
                let others = (loads[need.resourceId] ?? []).filter { $0.start < to && $0.end > from }
                for moment in [from] + others.map(\.start).filter({ $0 > from }) {
                    let active = others.filter { $0.start <= moment && $0.end > moment }
                    // A task that exceeds the capacity by itself still gets the resource for itself
                    guard !active.isEmpty, active.reduce(need.units, { $0 + $1.units }) > capacity[need.resourceId] ?? 0 else { continue }
                    return active.map(\.end).min()
                }
            }
            return nil
        }

        var waiting: [String: Int64] = [:]
        var ready = tasks.indices.filter { openLinks[$0] == 0 }
        while let next = ready.indices.min(by: { (priority[tasks[ready[$0]].id] ?? 0) < (priority[tasks[ready[$1]].id] ?? 0) }) {
            let i = ready.remove(at: next)
            let task = tasks[i]
            let isPinned = task.schedulingMode == .manual || task.constraintType == .MSO || task.constraintType == .MFO
            if task.taskType != .summary && !isPinned {
                var earliest = start[i]
                for link in incoming[task.id] ?? [] {
                    guard let p = index[link.predecessorId] else { continue }
                    let from = link.type == .FS || link.type == .FF ? end[p] : start[p]
                    var limit = calendar.addWorkingMinutes(link.lagMinutes, to: from)
                    if link.type == .FF || link.type == .SF { limit = calendar.addWorkingMinutes(-task.durationMinutes, to: limit) }
                    earliest = max(earliest, limit)
                }
                if task.durationMinutes > 0 { earliest = calendar.nextWorkingStart(from: earliest) }
                start[i] = earliest
                end[i] = calendar.addWorkingMinutes(task.durationMinutes, to: earliest)
                if isMovable(task) {
                    while let later = conflict(i, from: start[i], to: end[i]) {
                        start[i] = calendar.nextWorkingStart(from: later)
                        end[i] = calendar.addWorkingMinutes(task.durationMinutes, to: start[i])
                    }
                    if start[i] > earliest { waiting[task.id] = start[i] }
                    occupy(i)
                }
            }
            for link in outgoing[task.id] ?? [] {
                guard let s = index[link.successorId] else { continue }
                openLinks[s] -= 1
                if openLinks[s] == 0 { ready.append(s) }
            }
        }
        return waiting
    }

    /// For every task the tasks that depend on it, directly or not.
    private static func allFollowers(_ dependencies: [TaskDependency]) -> [String: Set<String>] {
        let next = Dictionary(grouping: dependencies, by: \.predecessorId).mapValues { $0.map(\.successorId) }
        var result: [String: Set<String>] = [:]
        for start in next.keys {
            var seen = Set<String>()
            var open = next[start] ?? []
            while let id = open.popLast() {
                if seen.insert(id).inserted { open += next[id] ?? [] }
            }
            result[start] = seen
        }
        return result
    }
}
