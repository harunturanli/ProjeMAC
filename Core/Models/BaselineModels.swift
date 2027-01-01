import Foundation
import GRDB

public struct Baseline: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "baselines"

    public var id: String
    public var projectId: String
    public var slotNumber: Int
    public var name: String
    public var capturedAt: Int64

    public enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case slotNumber = "slot_number"
        case name
        case capturedAt = "captured_at"
    }

    public init(
        id: String = UUID().uuidString,
        projectId: String,
        slotNumber: Int = 0,
        name: String = "Baseline 0",
        capturedAt: Int64 = Int64(Date().timeIntervalSince1970)
    ) {
        self.id = id
        self.projectId = projectId
        self.slotNumber = slotNumber
        self.name = name
        self.capturedAt = capturedAt
    }
}

public struct BaselineTask: Codable, Equatable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "baseline_tasks"

    public var baselineId: String
    public var taskId: String
    public var startDate: Int64
    public var endDate: Int64
    public var durationMinutes: Int
    public var cost: Double
    public var workMinutes: Int

    public enum CodingKeys: String, CodingKey {
        case baselineId = "baseline_id"
        case taskId = "task_id"
        case startDate = "start_date"
        case endDate = "end_date"
        case durationMinutes = "duration_minutes"
        case cost
        case workMinutes = "work_minutes"
    }

    public init(
        baselineId: String,
        taskId: String,
        startDate: Int64,
        endDate: Int64,
        durationMinutes: Int,
        cost: Double = 0.0,
        workMinutes: Int = 0
    ) {
        self.baselineId = baselineId
        self.taskId = taskId
        self.startDate = startDate
        self.endDate = endDate
        self.durationMinutes = durationMinutes
        self.cost = cost
        self.workMinutes = workMinutes
    }
}

public enum AttachmentItemType: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case risk
    case issue
    case checklist
    case file
}

public struct TaskAttachment: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "task_attachments"

    public var id: String
    public var taskId: String
    public var itemType: AttachmentItemType
    public var title: String
    public var description: String?
    public var status: String
    public var severity: Int?
    public var probability: Int?
    public var isCompleted: Bool
    public var localFileBookmark: Data?
    public var createdAt: Int64

    public enum CodingKeys: String, CodingKey {
        case id
        case taskId = "task_id"
        case itemType = "item_type"
        case title
        case description
        case status
        case severity
        case probability
        case isCompleted = "is_completed"
        case localFileBookmark = "local_file_bookmark"
        case createdAt = "created_at"
    }

    public init(
        id: String = UUID().uuidString,
        taskId: String,
        itemType: AttachmentItemType,
        title: String,
        description: String? = nil,
        status: String = "open",
        severity: Int? = nil,
        probability: Int? = nil,
        isCompleted: Bool = false,
        localFileBookmark: Data? = nil,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970)
    ) {
        self.id = id
        self.taskId = taskId
        self.itemType = itemType
        self.title = title
        self.description = description
        self.status = status
        self.severity = severity
        self.probability = probability
        self.isCompleted = isCompleted
        self.localFileBookmark = localFileBookmark
        self.createdAt = createdAt
    }
}
