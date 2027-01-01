import Foundation
import GRDB

public enum TaskType: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case task
    case summary
    case milestone
}

public enum SchedulingMode: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case auto
    case manual
}

public enum ConstraintType: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case ASAP
    case ALAP
    case MSO
    case MFO
    case SNET
    case SNLT
    case FNET
    case FNLT

    public var title: String {
        switch self {
        case .ASAP: return L("Olabildiğince erken")
        case .ALAP: return L("Olabildiğince geç")
        case .MSO: return L("Kesin başlangıç")
        case .MFO: return L("Kesin bitiş")
        case .SNET: return L("En erken başlangıç")
        case .SNLT: return L("En geç başlangıç")
        case .FNET: return L("En erken bitiş")
        case .FNLT: return L("En geç bitiş")
        }
    }

    /// True when the constraint date refers to the finish of the task instead of its start.
    public var limitsFinish: Bool {
        switch self {
        case .MFO, .FNET, .FNLT: return true
        case .ASAP, .ALAP, .MSO, .SNET, .SNLT: return false
        }
    }
}

public struct TaskItem: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "tasks"

    public var id: String
    public var projectId: String
    public var parentId: String?
    public var outlineLevel: Int
    public var wbsCode: String
    public var sortOrder: Int
    public var name: String
    public var notes: String?
    public var taskType: TaskType
    public var schedulingMode: SchedulingMode

    public var durationMinutes: Int
    public var startDate: Int64
    public var endDate: Int64
    public var earlyStart: Int64?
    public var earlyFinish: Int64?
    public var lateStart: Int64?
    public var lateFinish: Int64?
    public var totalSlackMinutes: Int
    public var freeSlackMinutes: Int
    public var isCritical: Bool

    public var constraintType: ConstraintType
    public var constraintDate: Int64?
    public var calendarId: String?

    public var percentComplete: Double
    public var actualStart: Int64?
    public var actualFinish: Int64?
    public var fixedCost: Double
    public var calculatedCost: Double
    public var actualCost: Double

    public var optimisticMinutes: Int?
    public var mostLikelyMinutes: Int?
    public var pessimisticMinutes: Int?

    public var kanbanColumn: String
    public var colorHex: String?
    public var isCollapsed: Bool

    public var createdAt: Int64
    public var updatedAt: Int64

    public enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case parentId = "parent_id"
        case outlineLevel = "outline_level"
        case wbsCode = "wbs_code"
        case sortOrder = "sort_order"
        case name
        case notes
        case taskType = "task_type"
        case schedulingMode = "scheduling_mode"
        case durationMinutes = "duration_minutes"
        case startDate = "start_date"
        case endDate = "end_date"
        case earlyStart = "early_start"
        case earlyFinish = "early_finish"
        case lateStart = "late_start"
        case lateFinish = "late_finish"
        case totalSlackMinutes = "total_slack_minutes"
        case freeSlackMinutes = "free_slack_minutes"
        case isCritical = "is_critical"
        case constraintType = "constraint_type"
        case constraintDate = "constraint_date"
        case calendarId = "calendar_id"
        case percentComplete = "percent_complete"
        case actualStart = "actual_start"
        case actualFinish = "actual_finish"
        case fixedCost = "fixed_cost"
        case calculatedCost = "calculated_cost"
        case actualCost = "actual_cost"
        case optimisticMinutes = "optimistic_minutes"
        case mostLikelyMinutes = "most_likely_minutes"
        case pessimisticMinutes = "pessimistic_minutes"
        case kanbanColumn = "kanban_column"
        case colorHex = "color_hex"
        case isCollapsed = "is_collapsed"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = UUID().uuidString,
        projectId: String,
        parentId: String? = nil,
        outlineLevel: Int = 0,
        wbsCode: String = "1",
        sortOrder: Int = 0,
        name: String,
        notes: String? = nil,
        taskType: TaskType = .task,
        schedulingMode: SchedulingMode = .auto,
        durationMinutes: Int = 480,
        startDate: Int64,
        endDate: Int64,
        earlyStart: Int64? = nil,
        earlyFinish: Int64? = nil,
        lateStart: Int64? = nil,
        lateFinish: Int64? = nil,
        totalSlackMinutes: Int = 0,
        freeSlackMinutes: Int = 0,
        isCritical: Bool = false,
        constraintType: ConstraintType = .ASAP,
        constraintDate: Int64? = nil,
        calendarId: String? = nil,
        percentComplete: Double = 0.0,
        actualStart: Int64? = nil,
        actualFinish: Int64? = nil,
        fixedCost: Double = 0.0,
        calculatedCost: Double = 0.0,
        actualCost: Double = 0.0,
        optimisticMinutes: Int? = nil,
        mostLikelyMinutes: Int? = nil,
        pessimisticMinutes: Int? = nil,
        kanbanColumn: String = "todo",
        colorHex: String? = nil,
        isCollapsed: Bool = false,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970),
        updatedAt: Int64 = Int64(Date().timeIntervalSince1970)
    ) {
        self.id = id
        self.projectId = projectId
        self.parentId = parentId
        self.outlineLevel = outlineLevel
        self.wbsCode = wbsCode
        self.sortOrder = sortOrder
        self.name = name
        self.notes = notes
        self.taskType = taskType
        self.schedulingMode = schedulingMode
        self.durationMinutes = durationMinutes
        self.startDate = startDate
        self.endDate = endDate
        self.earlyStart = earlyStart
        self.earlyFinish = earlyFinish
        self.lateStart = lateStart
        self.lateFinish = lateFinish
        self.totalSlackMinutes = totalSlackMinutes
        self.freeSlackMinutes = freeSlackMinutes
        self.isCritical = isCritical
        self.constraintType = constraintType
        self.constraintDate = constraintDate
        self.calendarId = calendarId
        self.percentComplete = percentComplete
        self.actualStart = actualStart
        self.actualFinish = actualFinish
        self.fixedCost = fixedCost
        self.calculatedCost = calculatedCost
        self.actualCost = actualCost
        self.optimisticMinutes = optimisticMinutes
        self.mostLikelyMinutes = mostLikelyMinutes
        self.pessimisticMinutes = pessimisticMinutes
        self.kanbanColumn = kanbanColumn
        self.colorHex = colorHex
        self.isCollapsed = isCollapsed
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
