import Foundation

/// The figures of the dashboard, worked out from the plan as it is now.
public struct DashboardSummary: Sendable, Equatable {
    public enum Status: String, CaseIterable, Sendable {
        case done = "Tamamlandı"
        case active = "Devam ediyor"
        case late = "Gecikti"
        case notStarted = "Başlamadı"

        public var title: String { L(key: rawValue) }
    }

    public struct Phase: Identifiable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let percent: Double
        public let start: Int64
        public let finish: Int64
        public let lateTasks: Int
    }

    public struct Share: Identifiable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let cost: Double

        public init(id: String, name: String, cost: Double) {
            self.id = id
            self.name = name
            self.cost = cost
        }
    }

    public struct Workload: Identifiable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let doneMinutes: Double
        public let totalMinutes: Double
    }

    public struct Milestone: Identifiable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let date: Int64
        public let status: Status
    }

    public struct LateTask: Identifiable, Sendable, Equatable {
        public let id: String
        public let name: String
        /// Working days since the task should have been finished, or started when `isStartMissed`
        public let days: Int
        public let isStartMissed: Bool
    }

    public struct CurvePoint: Identifiable, Sendable, Equatable {
        public var id: Int64 { date }
        public let date: Int64
        public let scheduled: Double
        public let baseline: Double?
    }

    public let now: Int64
    public let start: Int64
    public let finish: Int64
    public let taskCount: Int
    public let milestoneCount: Int
    /// 0–100, weighted by duration; 100 only when everything is finished
    public let percent: Double
    /// What should be finished by now: according to the baseline if there is one, otherwise to the schedule
    public let plannedPercent: Double
    public let hasBaseline: Bool
    public let remainingDays: Int
    /// Working minutes the finish has moved since the baseline; positive = later
    public let finishVarianceMinutes: Int?
    public let cost: Double
    public let costVariance: Double?
    /// The cost of the work finished so far
    public let earnedCost: Double
    public let openCriticalCount: Int
    public let counts: [Status: Int]
    public let curve: [CurvePoint]
    public let phases: [Phase]
    /// Largest first
    public let costShares: [Share]
    public let sharesAreByResource: Bool
    /// Most work first
    public let workloads: [Workload]
    public let milestones: [Milestone]
    /// Finish missed first, then start missed; the longest delay first
    public let lateTasks: [LateTask]

    /// The time on the user's clock in the form dates of tasks are kept in, which has no time zone.
    public static func currentTime(_ date: Date = Date(), timeZone: TimeZone = .current) -> Int64 {
        Int64(date.timeIntervalSince1970) + Int64(timeZone.secondsFromGMT(for: date))
    }

    public static func status(of task: TaskItem, now: Int64) -> Status {
        if task.percentComplete >= 100 { return .done }
        // Work due today is not late yet
        if task.endDate < now - now % 86_400 { return .late }
        return task.percentComplete > 0 ? .active : .notStarted
    }

    /// Nil when the project has no tasks.
    public init?(
        project: Project, tasks: [TaskItem], resources: [ResourceItem], assignments: [ResourceAssignment],
        baselineTasks: [BaselineTask], calendar: CalendarCalculator, now: Int64
    ) {
        let leaves = tasks.filter { $0.taskType != .summary }
        guard let first = leaves.map(\.startDate).min(), let last = leaves.map(\.endDate).max() else { return nil }
        let baseline = Dictionary(baselineTasks.map { ($0.taskId, $0) }, uniquingKeysWith: { a, _ in a })
        let baselineFinish = baselineTasks.map(\.endDate).max()
        let clock = WorkClock(
            calendar: calendar,
            from: min(first, baselineTasks.map(\.startDate).min() ?? first, now), to: max(last, baselineFinish ?? last, now)
        )
        let perDay = Double(project.minutesPerDay)

        self.now = now
        start = first
        finish = last
        milestoneCount = leaves.filter { $0.taskType == .milestone }.count
        taskCount = leaves.count - milestoneCount
        hasBaseline = baselineFinish != nil

        // Progress. Without any duration, as with milestones only, every task counts the same
        let hasDurations = leaves.contains { $0.durationMinutes > 0 }
        let weights = leaves.map { hasDurations ? Double(max(0, $0.durationMinutes)) : 1 }
        let totalWeight = weights.reduce(0, +)
        let average = zip(leaves, weights).reduce(0) { $0 + $1.0.percentComplete * $1.1 } / totalWeight
        percent = leaves.allSatisfy { $0.percentComplete >= 100 } ? 100 : min(99, average)

        // Expected progress: every task advances evenly over its working time
        struct Span { let from, to, weight: Double; let end: Int64 }
        let scheduled = zip(leaves, weights).map {
            Span(from: clock.minutes(at: $0.startDate), to: clock.minutes(at: $0.endDate), weight: $1, end: $0.endDate)
        }
        let planned = zip(leaves, weights).map { task, weight in
            let start = baseline[task.id]?.startDate ?? task.startDate, end = baseline[task.id]?.endDate ?? task.endDate
            return Span(from: clock.minutes(at: start), to: clock.minutes(at: end), weight: weight, end: end)
        }
        func expected(_ spans: [Span], at time: Int64) -> Double {
            let minute = clock.minutes(at: time)
            return spans.reduce(0) { sum, span in
                if time >= span.end { return sum + span.weight }
                guard span.to > span.from, minute > span.from else { return sum }
                return sum + span.weight * min(1, (minute - span.from) / (span.to - span.from))
            } / totalWeight * 100
        }
        let hasBaseline = hasBaseline
        plannedPercent = expected(hasBaseline ? planned : scheduled, at: now)

        let curveStart = min(first, baselineTasks.map(\.startDate).min() ?? first)
        let curveEnd = max(last, baselineFinish ?? last)
        // Whole days, so that nights do not turn the curve into a staircase
        let step = max(1, (curveEnd - curveStart) / 86_400 / 120) * 86_400
        let midnights = stride(from: curveStart - curveStart % 86_400 + step, to: curveEnd, by: Int64.Stride(step))
        let times = Set([curveStart, curveEnd] + midnights).sorted()
        curve = times.map {
            CurvePoint(date: $0, scheduled: expected(scheduled, at: $0), baseline: hasBaseline ? expected(planned, at: $0) : nil)
        }

        let remaining = max(0, clock.minutes(at: last) - clock.minutes(at: max(now, first)))
        remainingDays = Int((remaining / perDay).rounded(.up))
        finishVarianceMinutes = baselineFinish.map { calendar.workingMinutesBetween(start: $0, end: last) }

        // Costs. Fixed costs of summary tasks are in the total only
        func leafCost(_ task: TaskItem) -> Double { task.fixedCost + task.calculatedCost }
        let total = tasks.filter { $0.parentId == nil }.reduce(0) { $0 + leafCost($1) }
        cost = total
        earnedCost = leaves.reduce(0) { $0 + leafCost($1) * $1.percentComplete / 100 }
        costVariance = hasBaseline ? leaves.reduce(0) { $0 + leafCost($1) - (baseline[$1.id]?.cost ?? 0) } : nil

        var counts: [Status: Int] = [:]
        for task in leaves { counts[Self.status(of: task, now: now), default: 0] += 1 }
        self.counts = counts
        openCriticalCount = leaves.filter { $0.isCritical && $0.percentComplete < 100 }.count

        // Phases: the top level, or the one below it when a single task holds the whole project
        let children = Dictionary(grouping: tasks.filter { $0.parentId != nil }, by: { $0.parentId ?? "" })
        var top = tasks.filter { $0.parentId == nil }
        while top.count == 1, let inner = children[top[0].id], inner.contains(where: { $0.taskType == .summary }) { top = inner }
        func lateCount(below id: String) -> Int {
            (children[id] ?? []).reduce(0) {
                $0 + ($1.taskType == .summary ? lateCount(below: $1.id) : Self.status(of: $1, now: now) == .late ? 1 : 0)
            }
        }
        let summaries = top.filter { $0.taskType == .summary }
        phases = summaries.map {
            Phase(id: $0.id, name: $0.name, percent: $0.percentComplete, start: $0.startDate, finish: $0.endDate, lateTasks: lateCount(below: $0.id))
        }

        let leafById = Dictionary(leaves.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let byResource = Dictionary(grouping: assignments.filter { leafById[$0.taskId] != nil }, by: \.resourceId)
        sharesAreByResource = summaries.count < 2
        var shares = sharesAreByResource
            ? resources.map { r in Share(id: r.id, name: r.name, cost: (byResource[r.id] ?? []).reduce(0) { $0 + $1.plannedCost }) }
            : summaries.map { Share(id: $0.id, name: $0.name, cost: leafCost($0)) }
        let rest = total - shares.reduce(0) { $0 + $1.cost }
        if rest > 0.5 { shares.append(Share(id: "rest", name: sharesAreByResource ? L("Sabit maliyetler") : L("Diğer görevler"), cost: rest)) }
        costShares = shares.filter { $0.cost > 0 }.sorted { $0.cost > $1.cost }

        workloads = resources.filter { $0.resourceType == .work }.compactMap { resource in
            let assigned = byResource[resource.id] ?? []
            let total = assigned.reduce(0.0) { $0 + Double($1.workMinutes) }
            guard total > 0 else { return nil }
            let done = assigned.reduce(0.0) { $0 + Double($1.workMinutes) * (leafById[$1.taskId]?.percentComplete ?? 0) / 100 }
            return Workload(id: resource.id, name: resource.name, doneMinutes: done, totalMinutes: total)
        }.sorted { $0.totalMinutes > $1.totalMinutes }

        milestones = leaves.filter { $0.taskType == .milestone }.sorted { $0.endDate < $1.endDate }.map {
            Milestone(id: $0.id, name: $0.name, date: $0.endDate, status: Self.status(of: $0, now: now))
        }

        func days(since time: Int64) -> Int { Int(((clock.minutes(at: now) - clock.minutes(at: time)) / perDay).rounded(.down)) }
        lateTasks = leaves.compactMap { task -> LateTask? in
            guard task.percentComplete < 100 else { return nil }
            if Self.status(of: task, now: now) == .late { return LateTask(id: task.id, name: task.name, days: days(since: task.endDate), isStartMissed: false) }
            guard task.percentComplete == 0, task.startDate < now else { return nil }
            let missed = days(since: task.startDate)
            // A task that starts today is not worth a warning yet
            return missed > 0 ? LateTask(id: task.id, name: task.name, days: missed, isStartMissed: true) : nil
        }.sorted { ($0.isStartMissed ? 1 : 0, -$0.days) < ($1.isStartMissed ? 1 : 0, -$1.days) }
    }

    /// The milestones around the next open one, so that a long list still shows where the project stands.
    public func milestoneWindow(_ count: Int) -> [Milestone] {
        let next = milestones.firstIndex { $0.status != .done } ?? milestones.count
        let from = max(0, min(next - 1, milestones.count - count))
        return Array(milestones.dropFirst(from).prefix(count))
    }
}

/// Working minutes since the first day, fast enough to be asked for every task at every point of a curve.
private struct WorkClock {
    private let firstDay: Int64
    private var before: [Double] = [0]
    private var days: [[CalendarCalculator.Interval]] = []

    init(calendar: CalendarCalculator, from: Int64, to: Int64) {
        func day(_ time: Int64) -> Int64 { Int64((Double(time) / 86_400).rounded(.down)) }
        firstDay = day(from)
        // A mistyped year must not fill the memory
        let count = min(day(to) - firstDay + 1, 73_000)
        for index in 0..<max(1, count) {
            let hours = calendar.workingIntervals(onDayStart: (firstDay + index) * 86_400)
            days.append(hours)
            before.append(before[before.count - 1] + hours.reduce(0) { $0 + Double($1.end - $1.start) })
        }
    }

    func minutes(at time: Int64) -> Double {
        let offset = time - firstDay * 86_400
        guard offset > 0 else { return 0 }
        let index = Int(offset / 86_400)
        guard index < days.count else { return before[before.count - 1] }
        let minute = Double(offset % 86_400) / 60
        return before[index] + days[index].reduce(0) { $0 + max(0, min(minute, Double($1.end)) - Double($1.start)) }
    }
}
