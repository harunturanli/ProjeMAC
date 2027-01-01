import Foundation

public struct ScheduleResult: Sendable {
    public let tasks: [TaskItem]
    public let projectFinishDate: Int64
    public let violations: [ScheduleViolation]
    public let durationMs: Double

    public init(tasks: [TaskItem], projectFinishDate: Int64, violations: [ScheduleViolation], durationMs: Double) {
        self.tasks = tasks
        self.projectFinishDate = projectFinishDate
        self.violations = violations
        self.durationMs = durationMs
    }
}

public actor SchedulingEngine {
    public init() {}

    /// Runs full CPM scheduling (Forward Pass, Backward Pass, Slack, Critical Path, Constraints, Rollup).
    public func schedule(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        calendar: CalendarCalculator
    ) -> ScheduleResult {
        Self.compute(project: project, tasks: tasks, dependencies: dependencies, calendar: calendar)
    }

    /// The same on the thread of the caller, for the rare case that cannot wait, such as saving.
    public static func compute(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        calendar: CalendarCalculator
    ) -> ScheduleResult {
        let clockStart = ContinuousClock.now
        guard !tasks.isEmpty else {
            return ScheduleResult(tasks: [], projectFinishDate: project.startDate, violations: [], durationMs: 0)
        }

        // 1. Replace links on summary tasks by links on their subtasks, then detect circular dependencies
        let expansion = SummaryDependencyExpander.expand(tasks: tasks, dependencies: dependencies)
        var violations = ViolationResolver.detectCycles(tasks: tasks, dependencies: expansion.dependencies)
        let cycleEdgeIds = Set(violations.flatMap(\.dependencyIds))

        // Filter out cycle-breaking edges if cycles exist so we still produce a valid partial schedule
        let safeDeps = expansion.dependencies.filter { !cycleEdgeIds.contains($0.id) }
        violations.append(contentsOf: expansion.violations)

        var result = tasks
        let indexById = Dictionary(uniqueKeysWithValues: result.enumerated().map { ($1.id, $0) })

        // Identify summary task IDs (parents of other tasks or explicitly .summary)
        var parentIdsWithChildren = Set<String>()
        for t in result {
            if let pid = t.parentId { parentIdsWithChildren.insert(pid) }
        }
        let isSummary: [Bool] = result.map { $0.taskType == .summary || parentIdsWithChildren.contains($0.id) }

        // Build adjacency lists on non-summary schedulable tasks
        var preds: [[TaskDependency]] = Array(repeating: [], count: result.count)
        var succs: [[TaskDependency]] = Array(repeating: [], count: result.count)
        var inDegree: [Int] = Array(repeating: 0, count: result.count)

        for dep in safeDeps {
            guard let u = indexById[dep.predecessorId],
                  let v = indexById[dep.successorId],
                  !isSummary[u], !isSummary[v] else { continue }
            succs[u].append(dep)
            preds[v].append(dep)
            inDegree[v] += 1
        }

        // 2. Kahn's topological sort
        var queue: [Int] = []
        queue.reserveCapacity(result.count)
        for i in 0..<result.count where !isSummary[i] && inDegree[i] == 0 {
            queue.append(i)
        }

        var topoOrder: [Int] = []
        topoOrder.reserveCapacity(result.count)
        var qHead = 0
        while qHead < queue.count {
            let u = queue[qHead]
            qHead += 1
            topoOrder.append(u)
            for dep in succs[u] {
                if let v = indexById[dep.successorId] {
                    inDegree[v] -= 1
                    if inDegree[v] == 0 {
                        queue.append(v)
                    }
                }
            }
        }

        // Append any remaining non-summary nodes (defensive fallback)
        if topoOrder.count < result.count {
            let visited = Set(topoOrder)
            for i in 0..<result.count where !isSummary[i] && !visited.contains(i) {
                topoOrder.append(i)
            }
        }

        let projStart = calendar.nextWorkingStart(from: project.startDate)
        var earlyStart = Array(repeating: projStart, count: result.count)
        var earlyFinish = Array(repeating: projStart, count: result.count)

        // 3. Forward Pass
        for idx in topoOrder {
            let task = result[idx]
            let dur = task.taskType == .milestone ? 0 : max(0, task.durationMinutes)

            var es = projStart
            var hasPred = false
            var allowedByPreds = Int64.min
            for dep in preds[idx] {
                guard let pIdx = indexById[dep.predecessorId] else { continue }
                hasPred = true
                let pES = earlyStart[pIdx]
                let pEF = earlyFinish[pIdx]

                let candidateES: Int64
                switch dep.type {
                case .FS:
                    let target = calendar.addWorkingMinutes(dep.lagMinutes, to: pEF)
                    // A milestone takes place when its predecessor ends, not on the next morning
                    candidateES = dur == 0 ? calendar.milestoneTime(from: target) : calendar.nextWorkingStart(from: target)
                case .SS:
                    let target = calendar.addWorkingMinutes(dep.lagMinutes, to: pES)
                    candidateES = dur == 0 ? calendar.milestoneTime(from: target) : calendar.nextWorkingStart(from: target)
                case .FF:
                    let targetFinish = calendar.addWorkingMinutes(dep.lagMinutes, to: pEF)
                    candidateES = dur == 0 ? targetFinish : calendar.addWorkingMinutes(-dur, to: targetFinish)
                case .SF:
                    let targetFinish = calendar.addWorkingMinutes(dep.lagMinutes, to: pES)
                    candidateES = dur == 0 ? targetFinish : calendar.addWorkingMinutes(-dur, to: targetFinish)
                }

                if candidateES > es {
                    es = candidateES
                }
                allowedByPreds = max(allowedByPreds, candidateES)
            }

            if task.schedulingMode == .manual {
                let s = task.startDate
                earlyStart[idx] = s
                earlyFinish[idx] = dur == 0 ? s : calendar.addWorkingMinutes(dur, to: s)
                // The date stays as typed, but the user should know that a link is not kept
                if hasPred, task.percentComplete < 100, s < allowedByPreds, calendar.workingMinutesBetween(start: s, end: allowedByPreds) > 0 {
                    violations.append(ScheduleViolation(
                        kind: .constraintConflict,
                        message: L("'\(task.name)' elle planlandı ve öncüllerinin izin verdiğinden önce başlıyor."),
                        taskIds: [task.id],
                        resolutions: [
                            ViolationResolution(title: L("Otomatik planla"), actionType: "schedule_automatically", targetId: task.id)
                        ]
                    ))
                }
                continue
            }

            let predDrivenES = es
            let predDrivenEF = dur == 0 ? predDrivenES : calendar.addWorkingMinutes(dur, to: predDrivenES)

            // Without predecessors MSO/MFO dates are simply honoured; a deadline can still be impossible to meet.
            let isDeadline = task.constraintType == .SNLT || task.constraintType == .FNLT
            if hasPred || isDeadline, let conflict = ViolationResolver.detectConstraintConflict(
                task: task,
                predecessorDrivenStart: predDrivenES,
                predecessorDrivenFinish: predDrivenEF
            ) {
                violations.append(conflict)
            }

            func snap(_ date: Int64) -> Int64 {
                dur == 0 ? calendar.milestoneTime(from: date) : calendar.nextWorkingStart(from: date)
            }
            // Apply forward constraints
            if let cDate = task.constraintDate {
                switch task.constraintType {
                case .MSO:
                    es = snap(cDate)
                case .SNET:
                    let snapped = snap(cDate)
                    if snapped > es { es = snapped }
                case .MFO:
                    let reqStart = dur == 0 ? cDate : calendar.addWorkingMinutes(-dur, to: cDate)
                    es = snap(reqStart)
                case .FNET:
                    let reqStart = dur == 0 ? cDate : calendar.addWorkingMinutes(-dur, to: cDate)
                    let snapped = snap(reqStart)
                    if snapped > es { es = snapped }
                default:
                    break
                }
            }

            let ef = dur == 0 ? es : calendar.addWorkingMinutes(dur, to: es)
            earlyStart[idx] = es
            earlyFinish[idx] = ef
        }

        // Compute Project Finish Date
        var projectFinish = projStart
        for idx in topoOrder {
            if earlyFinish[idx] > projectFinish {
                projectFinish = earlyFinish[idx]
            }
        }

        /// Latest finish of a task that does not push its successors past the given dates.
        func latestFinish(_ idx: Int, duration dur: Int, successorStarts: [Int64], successorFinishes: [Int64]) -> Int64 {
            var lf = projectFinish
            for dep in succs[idx] {
                guard let sIdx = indexById[dep.successorId] else { continue }
                let sStart = successorStarts[sIdx]
                let sFinish = successorFinishes[sIdx]

                let candidateLF: Int64
                switch dep.type {
                case .FS:
                    candidateLF = calendar.addWorkingMinutes(-dep.lagMinutes, to: sStart)
                case .SS:
                    let reqLS = calendar.addWorkingMinutes(-dep.lagMinutes, to: sStart)
                    candidateLF = dur == 0 ? reqLS : calendar.addWorkingMinutes(dur, to: reqLS)
                case .FF:
                    candidateLF = calendar.addWorkingMinutes(-dep.lagMinutes, to: sFinish)
                case .SF:
                    let reqLS = calendar.addWorkingMinutes(-dep.lagMinutes, to: sFinish)
                    candidateLF = dur == 0 ? reqLS : calendar.addWorkingMinutes(dur, to: reqLS)
                }

                if candidateLF < lf {
                    lf = candidateLF
                }
            }
            // A successor starting at 09:00 means this task ends at the previous working end, not at 09:00.
            return dur == 0 ? lf : calendar.previousWorkingEnd(from: lf)
        }

        // 4. Backward Pass
        var lateStart = Array(repeating: projectFinish, count: result.count)
        var lateFinish = Array(repeating: projectFinish, count: result.count)

        for idx in topoOrder.reversed() {
            let task = result[idx]
            let dur = task.taskType == .milestone ? 0 : max(0, task.durationMinutes)

            var lf = latestFinish(idx, duration: dur, successorStarts: lateStart, successorFinishes: lateFinish)

            // Apply backward constraints
            if let cDate = task.constraintDate {
                switch task.constraintType {
                case .MFO:
                    lf = cDate
                case .FNLT:
                    if cDate < lf { lf = cDate }
                case .MSO:
                    let reqLF = dur == 0 ? cDate : calendar.addWorkingMinutes(dur, to: cDate)
                    lf = reqLF
                case .SNLT:
                    let reqLF = dur == 0 ? cDate : calendar.addWorkingMinutes(dur, to: cDate)
                    if reqLF < lf { lf = reqLF }
                default:
                    break
                }
            }

            let ls = dur == 0 ? lf : calendar.addWorkingMinutes(-dur, to: lf)
            lateFinish[idx] = lf
            lateStart[idx] = ls
        }

        // ALAP tasks move as late as their successors' scheduled dates allow (successors first).
        var scheduledStart = earlyStart
        var scheduledFinish = earlyFinish
        for idx in topoOrder.reversed() where result[idx].constraintType == .ALAP && result[idx].schedulingMode == .auto {
            let dur = result[idx].taskType == .milestone ? 0 : max(0, result[idx].durationMinutes)
            let finish = latestFinish(idx, duration: dur, successorStarts: scheduledStart, successorFinishes: scheduledFinish)
            let start = dur == 0 ? finish : calendar.addWorkingMinutes(-dur, to: finish)
            if start > earlyStart[idx] {
                scheduledStart[idx] = start
                scheduledFinish[idx] = finish
            }
        }

        // 5. Commit dates, Total Slack, Free Slack, Critical Path
        for idx in topoOrder {
            let es = earlyStart[idx]
            let ef = earlyFinish[idx]
            let ls = lateStart[idx]
            let lf = lateFinish[idx]

            let totalSlack = calendar.workingMinutesBetween(start: es, end: ls)

            // Free slack = min(succ.ES - lag - ef) over FS successors (or totalSlack if no successors)
            var freeSlack = totalSlack
            if !succs[idx].isEmpty {
                var minGap = Int.max
                for dep in succs[idx] {
                    guard let sIdx = indexById[dep.successorId] else { continue }
                    let gap: Int
                    switch dep.type {
                    case .FS:
                        let effTarget = calendar.addWorkingMinutes(-dep.lagMinutes, to: earlyStart[sIdx])
                        gap = calendar.workingMinutesBetween(start: ef, end: effTarget)
                    case .SS:
                        let effTarget = calendar.addWorkingMinutes(-dep.lagMinutes, to: earlyStart[sIdx])
                        gap = calendar.workingMinutesBetween(start: es, end: effTarget)
                    case .FF:
                        let effTarget = calendar.addWorkingMinutes(-dep.lagMinutes, to: earlyFinish[sIdx])
                        gap = calendar.workingMinutesBetween(start: ef, end: effTarget)
                    case .SF:
                        let effTarget = calendar.addWorkingMinutes(-dep.lagMinutes, to: earlyFinish[sIdx])
                        gap = calendar.workingMinutesBetween(start: es, end: effTarget)
                    }
                    if gap < minGap { minGap = gap }
                }
                if minGap != Int.max {
                    freeSlack = max(0, minGap)
                }
            }

            result[idx].earlyStart = es
            result[idx].earlyFinish = ef
            result[idx].lateStart = ls
            result[idx].lateFinish = lf
            result[idx].totalSlackMinutes = totalSlack
            result[idx].freeSlackMinutes = freeSlack
            result[idx].isCritical = totalSlack <= 0

            result[idx].startDate = scheduledStart[idx]
            result[idx].endDate = scheduledFinish[idx]
        }

        // A summary that has no subtasks yet starts with the project
        for i in result.indices where isSummary[i] && !parentIdsWithChildren.contains(result[i].id) && result[i].schedulingMode == .auto {
            result[i].startDate = projStart
            result[i].endDate = calendar.addWorkingMinutes(max(0, result[i].durationMinutes), to: projStart)
        }

        // 6. Roll up summary tasks & WBS codes
        let rolledUp = SummaryRollupEngine.rollup(tasks: result, calendar: calendar)

        let elapsed = clockStart.duration(to: .now)
        let ms = Double(elapsed.components.seconds) * 1000.0 + Double(elapsed.components.attoseconds) / 1e15

        return ScheduleResult(
            tasks: rolledUp,
            projectFinishDate: projectFinish,
            violations: violations,
            durationMs: ms
        )
    }
}
