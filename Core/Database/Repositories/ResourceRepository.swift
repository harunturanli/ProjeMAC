import Foundation
import GRDB

public struct ResourceRepository: Sendable {
    private let db: DatabaseManager

    public init(db: DatabaseManager) {
        self.db = db
    }

    public func fetchResources(projectId: String) throws -> [ResourceItem] {
        try db.read { db in
            try ResourceItem
                .filter(Column("project_id") == projectId)
                .order(Column.rowID.asc) // the order they were added in; see ProjectStateRepository
                .fetchAll(db)
        }
    }

    public func saveResource(_ resource: ResourceItem) throws {
        try db.write { db in
            try resource.save(db)
        }
    }

    public func deleteResource(id: String) throws {
        try db.write { db in
            _ = try ResourceItem.deleteOne(db, key: id)
        }
    }

    public func fetchAssignments(taskId: String) throws -> [ResourceAssignment] {
        try db.read { db in
            try ResourceAssignment
                .filter(Column("task_id") == taskId)
                .fetchAll(db)
        }
    }

    public func fetchAllAssignments(projectId: String) throws -> [ResourceAssignment] {
        try db.read { db in
            try ResourceAssignment.fetchAll(db, sql: """
                SELECT a.*
                FROM assignments a
                INNER JOIN tasks t ON t.id = a.task_id
                WHERE t.project_id = ?
                """, arguments: [projectId])
        }
    }

    public func saveAssignment(_ assignment: ResourceAssignment) throws {
        try db.write { db in
            try assignment.save(db)
        }
    }

    public func deleteAssignment(id: String) throws {
        try db.write { db in
            _ = try ResourceAssignment.deleteOne(db, key: id)
        }
    }
}
