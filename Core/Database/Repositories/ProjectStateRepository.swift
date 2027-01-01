import Foundation
import GRDB

/// Writes the complete in-memory project state in a single transaction, so the file always
/// matches what is on screen: rows missing from memory are deleted and a failure changes nothing.
public struct ProjectStateRepository: Sendable {
    private let db: DatabaseManager

    public init(db: DatabaseManager) {
        self.db = db
    }

    public func save(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        resources: [ResourceItem],
        assignments: [ResourceAssignment],
        baselineTasks: [BaselineTask],
        calendars: [WorkCalendar] = [],
        calendarExceptions: [CalendarException] = []
    ) throws {
        let pid = project.id
        let taskIds = Set(tasks.map(\.id))
        let resourceIds = Set(resources.map(\.id))

        // The schema allows one link per task pair and one assignment per task/resource pair.
        var seenLinks = Set<[String]>()
        let links = dependencies.filter {
            taskIds.contains($0.predecessorId) && taskIds.contains($0.successorId)
                && seenLinks.insert([$0.predecessorId, $0.successorId]).inserted
        }
        var seenAssignments = Set<[String]>()
        let validAssignments = assignments.filter {
            taskIds.contains($0.taskId) && resourceIds.contains($0.resourceId)
                && seenAssignments.insert([$0.taskId, $0.resourceId]).inserted
        }

        try db.write { db in
            // A task may reference a parent that is written later in the same transaction.
            try db.execute(sql: "PRAGMA defer_foreign_keys = ON")
            try project.save(db)
            // Empty only when the caller has no calendars to manage
            if !calendars.isEmpty {
                for calendar in calendars { try calendar.save(db) }
                let calendarIds = Set(calendars.map(\.id))
                let stored = try String.fetchAll(db, sql: """
                    SELECT e.id FROM calendar_exceptions e INNER JOIN calendars c ON c.id = e.calendar_id WHERE c.project_id = ?
                    """, arguments: [pid])
                let kept = calendarExceptions.filter { calendarIds.contains($0.calendarId) }
                for id in Set(stored).subtracting(kept.map(\.id)) {
                    _ = try CalendarException.deleteOne(db, key: id)
                }
                for exception in kept { try exception.save(db) }
            }

            let storedLinks = try String.fetchAll(db, sql: "SELECT id FROM dependencies WHERE project_id = ?", arguments: [pid])
            for id in Set(storedLinks).subtracting(links.map(\.id)) {
                _ = try TaskDependency.deleteOne(db, key: id)
            }
            let storedAssignments = try String.fetchAll(db, sql: """
                SELECT a.id FROM assignments a INNER JOIN tasks t ON t.id = a.task_id WHERE t.project_id = ?
                """, arguments: [pid])
            for id in Set(storedAssignments).subtracting(validAssignments.map(\.id)) {
                _ = try ResourceAssignment.deleteOne(db, key: id)
            }

            for resource in resources { try resource.save(db) }
            for task in tasks { try task.save(db) }

            // After the upserts, so that kept tasks have already left a deleted parent (ON DELETE CASCADE).
            let storedTasks = try String.fetchAll(db, sql: "SELECT id FROM tasks WHERE project_id = ?", arguments: [pid])
            for id in Set(storedTasks).subtracting(taskIds) {
                _ = try TaskItem.deleteOne(db, key: id)
            }
            let storedResources = try String.fetchAll(db, sql: "SELECT id FROM resources WHERE project_id = ?", arguments: [pid])
            for id in Set(storedResources).subtracting(resourceIds) {
                _ = try ResourceItem.deleteOne(db, key: id)
            }

            // After the resources, which may have used one of them
            if !calendars.isEmpty {
                let storedCalendars = try String.fetchAll(db, sql: "SELECT id FROM calendars WHERE project_id = ?", arguments: [pid])
                for id in Set(storedCalendars).subtracting(calendars.map(\.id)) {
                    _ = try WorkCalendar.deleteOne(db, key: id)
                }
            }
            for link in links { try link.save(db) }
            for assignment in validAssignments { try assignment.save(db) }
            // Deleting a task cascades to its baseline rows; undoing the deletion has to restore them.
            for row in baselineTasks where taskIds.contains(row.taskId) { try row.save(db) }
        }
    }
}
