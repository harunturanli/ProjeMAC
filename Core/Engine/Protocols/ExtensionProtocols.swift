import Foundation

// MARK: - Phase 2 & 3 Architectural Extension Protocols

public struct OverallocationConflict: Sendable, Equatable {
    public let resourceId: String
    public let dayEpoch: Int64
    public let allocatedUnits: Double
    public let maxUnits: Double
    public let taskIds: [String]

    public init(resourceId: String, dayEpoch: Int64, allocatedUnits: Double, maxUnits: Double, taskIds: [String]) {
        self.resourceId = resourceId
        self.dayEpoch = dayEpoch
        self.allocatedUnits = allocatedUnits
        self.maxUnits = maxUnits
        self.taskIds = taskIds
    }
}

public protocol ResourceLevelingProtocol: Sendable {
    func detectOverallocations(
        tasks: [TaskItem],
        resources: [ResourceItem],
        assignments: [ResourceAssignment]
    ) async -> [OverallocationConflict]

    func levelResources(
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        resources: [ResourceItem],
        assignments: [ResourceAssignment]
    ) async throws -> [TaskItem]
}

public struct MonteCarloResult: Sendable, Equatable {
    public let iterations: Int
    public let p50FinishDate: Int64
    public let p80FinishDate: Int64
    public let p95FinishDate: Int64
    public let histogramBuckets: [(finishDate: Int64, count: Int)]

    public init(
        iterations: Int,
        p50FinishDate: Int64,
        p80FinishDate: Int64,
        p95FinishDate: Int64,
        histogramBuckets: [(finishDate: Int64, count: Int)]
    ) {
        self.iterations = iterations
        self.p50FinishDate = p50FinishDate
        self.p80FinishDate = p80FinishDate
        self.p95FinishDate = p95FinishDate
        self.histogramBuckets = histogramBuckets
    }

    public static func == (lhs: MonteCarloResult, rhs: MonteCarloResult) -> Bool {
        lhs.iterations == rhs.iterations &&
        lhs.p50FinishDate == rhs.p50FinishDate &&
        lhs.p80FinishDate == rhs.p80FinishDate &&
        lhs.p95FinishDate == rhs.p95FinishDate &&
        lhs.histogramBuckets.count == rhs.histogramBuckets.count
    }
}

public protocol MonteCarloProtocol: Sendable {
    func runSimulation(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        iterations: Int
    ) async throws -> MonteCarloResult
}

public struct EVMMetrics: Sendable, Equatable {
    public let plannedValue: Double   // PV
    public let earnedValue: Double    // EV
    public let actualCost: Double     // AC
    public let scheduleVariance: Double // SV = EV - PV
    public let costVariance: Double     // CV = EV - AC
    public let spi: Double              // EV / PV
    public let cpi: Double              // EV / AC
    public let eac: Double              // Estimate at Completion
    public let vac: Double              // Variance at Completion

    public init(
        plannedValue: Double,
        earnedValue: Double,
        actualCost: Double,
        scheduleVariance: Double,
        costVariance: Double,
        spi: Double,
        cpi: Double,
        eac: Double,
        vac: Double
    ) {
        self.plannedValue = plannedValue
        self.earnedValue = earnedValue
        self.actualCost = actualCost
        self.scheduleVariance = scheduleVariance
        self.costVariance = costVariance
        self.spi = spi
        self.cpi = cpi
        self.eac = eac
        self.vac = vac
    }
}

public protocol EVMProtocol: Sendable {
    func computeMetrics(
        tasks: [TaskItem],
        baselineTasks: [BaselineTask],
        statusDate: Int64
    ) async -> EVMMetrics
}

public protocol AIAssistantProtocol: Sendable {
    func generateWBS(from prompt: String, projectStart: Int64) async throws -> [TaskItem]
    func summarizeCriticalPathRisks(tasks: [TaskItem], dependencies: [TaskDependency]) async throws -> String
}
