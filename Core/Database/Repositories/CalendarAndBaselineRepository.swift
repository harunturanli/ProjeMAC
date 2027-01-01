import Foundation
import GRDB

public struct CalendarRepository: Sendable {
    private let db: DatabaseManager

    public init(db: DatabaseManager) {
        self.db = db
    }

    public func fetchCalendars(projectId: String) throws -> [WorkCalendar] {
        try db.read { db in
            try WorkCalendar
                .filter(Column("project_id") == projectId)
                .fetchAll(db)
        }
    }

    public func saveCalendar(_ calendar: WorkCalendar) throws {
        try db.write { db in
            try calendar.save(db)
        }
    }

    public func fetchExceptions(calendarId: String) throws -> [CalendarException] {
        try db.read { db in
            try CalendarException
                .filter(Column("calendar_id") == calendarId)
                .order(Column("start_date").asc)
                .fetchAll(db)
        }
    }

    public func saveException(_ exception: CalendarException) throws {
        try db.write { db in
            try exception.save(db)
        }
    }

    public func deleteException(id: String) throws {
        try db.write { db in
            _ = try CalendarException.deleteOne(db, key: id)
        }
    }
}

public struct BaselineRepository: Sendable {
    private let db: DatabaseManager

    public init(db: DatabaseManager) {
        self.db = db
    }

    public func fetchBaselines(projectId: String) throws -> [Baseline] {
        try db.read { db in
            try Baseline
                .filter(Column("project_id") == projectId)
                .order(Column("slot_number").asc)
                .fetchAll(db)
        }
    }

    public func fetchBaselineTasks(baselineId: String) throws -> [BaselineTask] {
        try db.read { db in
            try BaselineTask
                .filter(Column("baseline_id") == baselineId)
                .fetchAll(db)
        }
    }

    public func captureBaseline(projectId: String, slotNumber: Int = 0, name: String = "Baseline 0", tasks: [TaskItem]) throws -> Baseline {
        let baseline = Baseline(projectId: projectId, slotNumber: slotNumber, name: name)
        try db.write { db in
            try Baseline
                .filter(Column("project_id") == projectId && Column("slot_number") == slotNumber)
                .deleteAll(db)
            try baseline.insert(db)
            for task in tasks {
                let bt = BaselineTask(
                    baselineId: baseline.id,
                    taskId: task.id,
                    startDate: task.startDate,
                    endDate: task.endDate,
                    durationMinutes: task.durationMinutes,
                    cost: task.calculatedCost + task.fixedCost,
                    workMinutes: task.durationMinutes
                )
                try bt.insert(db)
            }
        }
        return baseline
    }

    public func clearBaseline(projectId: String, slotNumber: Int = 0) throws {
        _ = try db.write { db in
            try Baseline
                .filter(Column("project_id") == projectId && Column("slot_number") == slotNumber)
                .deleteAll(db)
        }
    }
}
