import Foundation
import GRDB

public enum DependencyType: String, Codable, CaseIterable, Sendable, DatabaseValueConvertible {
    case FS
    case SS
    case FF
    case SF
}

public struct TaskDependency: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "dependencies"

    public var id: String
    public var projectId: String
    public var predecessorId: String
    public var successorId: String
    public var type: DependencyType
    public var lagMinutes: Int

    public enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case predecessorId = "predecessor_id"
        case successorId = "successor_id"
        case type
        case lagMinutes = "lag_minutes"
    }

    public init(
        id: String = UUID().uuidString,
        projectId: String,
        predecessorId: String,
        successorId: String,
        type: DependencyType = .FS,
        lagMinutes: Int = 0
    ) {
        self.id = id
        self.projectId = projectId
        self.predecessorId = predecessorId
        self.successorId = successorId
        self.type = type
        self.lagMinutes = lagMinutes
    }
}
