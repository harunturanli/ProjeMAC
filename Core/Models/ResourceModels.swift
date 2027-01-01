import Foundation
import GRDB

public enum ResourceType: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case work
    case material
    case cost
}

public struct ResourceItem: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "resources"

    public var id: String
    public var projectId: String
    public var name: String
    public var initials: String?
    public var resourceType: ResourceType
    public var email: String?
    public var groupName: String?
    public var maxUnits: Double
    public var standardRate: Double
    public var overtimeRate: Double
    public var costPerUse: Double
    public var calendarId: String?

    public enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case name
        case initials
        case resourceType = "resource_type"
        case email
        case groupName = "group_name"
        case maxUnits = "max_units"
        case standardRate = "standard_rate"
        case overtimeRate = "overtime_rate"
        case costPerUse = "cost_per_use"
        case calendarId = "calendar_id"
    }

    public init(
        id: String = UUID().uuidString,
        projectId: String,
        name: String,
        initials: String? = nil,
        resourceType: ResourceType = .work,
        email: String? = nil,
        groupName: String? = nil,
        maxUnits: Double = 1.0,
        standardRate: Double = 0.0,
        overtimeRate: Double = 0.0,
        costPerUse: Double = 0.0,
        calendarId: String? = nil
    ) {
        self.id = id
        self.projectId = projectId
        self.name = name
        self.initials = initials
        self.resourceType = resourceType
        self.email = email
        self.groupName = groupName
        self.maxUnits = maxUnits
        self.standardRate = standardRate
        self.overtimeRate = overtimeRate
        self.costPerUse = costPerUse
        self.calendarId = calendarId
    }

    /// Work is charged per hour; material and cost resources are charged per assigned unit.
    public func cost(durationMinutes: Int, units: Double) -> Double {
        let quantity = resourceType == .work ? Double(durationMinutes) / 60.0 * units : units
        return quantity * standardRate + costPerUse
    }
}

public struct ResourceAssignment: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "assignments"

    public var id: String
    public var taskId: String
    public var resourceId: String
    public var units: Double
    public var workMinutes: Int
    public var actualWorkMinutes: Int
    public var plannedCost: Double
    public var actualCost: Double

    public enum CodingKeys: String, CodingKey {
        case id
        case taskId = "task_id"
        case resourceId = "resource_id"
        case units
        case workMinutes = "work_minutes"
        case actualWorkMinutes = "actual_work_minutes"
        case plannedCost = "planned_cost"
        case actualCost = "actual_cost"
    }

    public init(
        id: String = UUID().uuidString,
        taskId: String,
        resourceId: String,
        units: Double = 1.0,
        workMinutes: Int = 0,
        actualWorkMinutes: Int = 0,
        plannedCost: Double = 0.0,
        actualCost: Double = 0.0
    ) {
        self.id = id
        self.taskId = taskId
        self.resourceId = resourceId
        self.units = units
        self.workMinutes = workMinutes
        self.actualWorkMinutes = actualWorkMinutes
        self.plannedCost = plannedCost
        self.actualCost = actualCost
    }
}
