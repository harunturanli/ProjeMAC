import Foundation
import GRDB

/// Writes the complete in-memory project state in a single transaction, so the file always
/// matches what is on screen: rows missing from memory are deleted and a failure changes nothing.
/// `baselines` are those of slot 0, the only one in use; nil leaves the stored ones as they are, and so it does for
/// `logos` and `region`.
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
        calendarExceptions: [CalendarException] = [],
        baselines: [Baseline]? = nil,
        logos: ProjectLogos? = nil,
        region: RegionalSettings? = nil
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
            if let logos { try Self.save(logos, projectId: pid, in: db) }
            if let region { try Self.save(region, projectId: pid, in: db) }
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
            // Most rows are as they were; writing all of them takes long in large projects
            let old = Dictionary(uniqueKeysWithValues: try TaskItem.filter(Column("project_id") == pid).fetchAll(db).map { ($0.id, $0) })
            for task in tasks where old[task.id] != task { try task.save(db) }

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
            // Resources are shown in the order of their rows. Undoing a deletion adds the row at the end again.
            let storedOrder = try String.fetchAll(db, sql: "SELECT id FROM resources WHERE project_id = ? ORDER BY rowid", arguments: [pid])
            if storedOrder != resources.map(\.id) {
                let last = try Int64.fetchOne(db, sql: "SELECT MAX(rowid) FROM resources") ?? 0
                for (i, resource) in resources.enumerated() {
                    try db.execute(sql: "UPDATE resources SET rowid = ? WHERE id = ?", arguments: [last + 1 + Int64(i), resource.id])
                }
            }

            if let baselines {
                let storedBaselines = try String.fetchAll(db, sql: "SELECT id FROM baselines WHERE project_id = ? AND slot_number = 0", arguments: [pid])
                for id in Set(storedBaselines).subtracting(baselines.map(\.id)) {
                    _ = try Baseline.deleteOne(db, key: id)
                }
                for baseline in baselines { try baseline.save(db) }
            }
            let oldLinks = Dictionary(
                uniqueKeysWithValues: try TaskDependency.filter(Column("project_id") == pid).fetchAll(db).map { ($0.id, $0) }
            )
            for link in links where oldLinks[link.id] != link { try link.save(db) }
            let oldAssignments = Dictionary(uniqueKeysWithValues: try ResourceAssignment.fetchAll(db).map { ($0.id, $0) })
            for assignment in validAssignments where oldAssignments[assignment.id] != assignment { try assignment.save(db) }
            // Deleting a task cascades to its baseline rows; undoing the deletion has to restore them.
            let oldRows = Dictionary(uniqueKeysWithValues: try BaselineTask.fetchAll(db).map { ([$0.baselineId, $0.taskId], $0) })
            for row in baselineTasks where taskIds.contains(row.taskId) && oldRows[[row.baselineId, row.taskId]] != row { try row.save(db) }
        }
    }

    // MARK: Region

    public func fetchRegion(projectId: String) throws -> RegionalSettings {
        let text = try db.read { try String.fetchOne($0, sql: "SELECT settings FROM project_regions WHERE project_id = ?", arguments: [projectId]) }
        return text.flatMap { try? JSONDecoder().decode(RegionalSettings.self, from: Data($0.utf8)) } ?? RegionalSettings()
    }

    private static func save(_ region: RegionalSettings, projectId: String, in db: Database) throws {
        guard region != RegionalSettings() else {
            return try db.execute(sql: "DELETE FROM project_regions WHERE project_id = ?", arguments: [projectId])
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        try db.execute(sql: """
            INSERT INTO project_regions (project_id, settings) VALUES (?, ?)
            ON CONFLICT(project_id) DO UPDATE SET settings = excluded.settings WHERE settings <> excluded.settings
            """, arguments: [projectId, String(decoding: try encoder.encode(region), as: UTF8.self)])
    }

    // MARK: Logos

    public func fetchLogos(projectId: String) throws -> ProjectLogos {
        try db.read { db in
            func image(_ kind: String) throws -> Data? {
                try Data.fetchOne(db, sql: "SELECT image FROM project_logos WHERE project_id = ? AND kind = ?", arguments: [projectId, kind])
            }
            let company = try image("company")
            return ProjectLogos(
                company: company.flatMap { $0.isEmpty ? nil : $0 }, customer: try image("customer"), isCompanyDecided: company != nil
            )
        }
    }

    private static func save(_ logos: ProjectLogos, projectId: String, in db: Database) throws {
        let company = logos.company ?? (logos.isCompanyDecided ? Data() : nil)
        for (kind, image) in [("company", company), ("customer", logos.customer)] {
            if let image {
                // The project is saved after every change, its logos hardly ever differ
                try db.execute(sql: """
                    INSERT INTO project_logos (project_id, kind, image) VALUES (?, ?, ?)
                    ON CONFLICT(project_id, kind) DO UPDATE SET image = excluded.image WHERE image IS NOT excluded.image
                    """, arguments: [projectId, kind, image])
            } else {
                try db.execute(sql: "DELETE FROM project_logos WHERE project_id = ? AND kind = ?", arguments: [projectId, kind])
            }
        }
    }
}
