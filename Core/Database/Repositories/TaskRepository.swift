import Foundation
import GRDB

public struct TaskRepository: Sendable {
    private let db: DatabaseManager

    public init(db: DatabaseManager) {
        self.db = db
    }

    public func fetchProject(id: String? = nil) throws -> Project? {
        try db.read { db in
            if let id {
                return try Project.fetchOne(db, key: id)
            }
            return try Project.fetchOne(db)
        }
    }

    public func saveProject(_ project: Project) throws {
        try db.write { db in
            try project.save(db)
        }
    }

    public func fetchTasks(projectId: String) throws -> [TaskItem] {
        try db.read { db in
            try TaskItem
                .filter(Column("project_id") == projectId)
                .order(Column("sort_order").asc)
                .fetchAll(db)
        }
    }

    public func saveTask(_ task: TaskItem) throws {
        try db.write { db in
            try task.save(db)
        }
    }

    public func saveTasks(_ tasks: [TaskItem]) throws {
        try db.write { db in
            for task in tasks {
                try task.save(db)
            }
        }
    }

    public func deleteTask(id: String) throws {
        try db.write { db in
            _ = try TaskItem.deleteOne(db, key: id)
        }
    }

    public func fetchDependencies(projectId: String) throws -> [TaskDependency] {
        try db.read { db in
            try TaskDependency
                .filter(Column("project_id") == projectId)
                .fetchAll(db)
        }
    }

    public func saveDependency(_ dep: TaskDependency) throws {
        try db.write { db in
            try dep.save(db)
        }
    }

    public func deleteDependency(id: String) throws {
        try db.write { db in
            _ = try TaskDependency.deleteOne(db, key: id)
        }
    }

    public func fetchAttachments(taskId: String) throws -> [TaskAttachment] {
        try db.read { db in
            try TaskAttachment
                .filter(Column("task_id") == taskId)
                .order(Column("created_at").asc)
                .fetchAll(db)
        }
    }

    public func saveAttachment(_ attachment: TaskAttachment) throws {
        try db.write { db in
            try attachment.save(db)
        }
    }
}
