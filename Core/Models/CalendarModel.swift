import Foundation
import GRDB

public struct WorkingInterval: Codable, Equatable, Sendable {
    public var start: String // "HH:mm"
    public var end: String   // "HH:mm"

    public init(start: String, end: String) {
        self.start = start
        self.end = end
    }
}

public struct WorkingWeek: Codable, Equatable, Sendable {
    public var mon: [WorkingInterval]
    public var tue: [WorkingInterval]
    public var wed: [WorkingInterval]
    public var thu: [WorkingInterval]
    public var fri: [WorkingInterval]
    public var sat: [WorkingInterval]
    public var sun: [WorkingInterval]

    public static let standard = WorkingWeek(
        mon: [WorkingInterval(start: "09:00", end: "12:00"), WorkingInterval(start: "13:00", end: "18:00")],
        tue: [WorkingInterval(start: "09:00", end: "12:00"), WorkingInterval(start: "13:00", end: "18:00")],
        wed: [WorkingInterval(start: "09:00", end: "12:00"), WorkingInterval(start: "13:00", end: "18:00")],
        thu: [WorkingInterval(start: "09:00", end: "12:00"), WorkingInterval(start: "13:00", end: "18:00")],
        fri: [WorkingInterval(start: "09:00", end: "12:00"), WorkingInterval(start: "13:00", end: "18:00")],
        sat: [],
        sun: []
    )

    public init(
        mon: [WorkingInterval],
        tue: [WorkingInterval],
        wed: [WorkingInterval],
        thu: [WorkingInterval],
        fri: [WorkingInterval],
        sat: [WorkingInterval],
        sun: [WorkingInterval]
    ) {
        self.mon = mon
        self.tue = tue
        self.wed = wed
        self.thu = thu
        self.fri = fri
        self.sat = sat
        self.sun = sun
    }

    public func toJSONString() -> String {
        guard let data = try? JSONEncoder().encode(self),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }

    public static func fromJSONString(_ json: String) -> WorkingWeek {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(WorkingWeek.self, from: data) else {
            return .standard
        }
        return decoded
    }
}

public struct WorkCalendar: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "calendars"

    public var id: String
    public var projectId: String
    public var name: String
    public var isBaseCalendar: Bool
    public var baseCalendarId: String?
    public var workingWeekJson: String

    public enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case name
        case isBaseCalendar = "is_base_calendar"
        case baseCalendarId = "base_calendar_id"
        case workingWeekJson = "working_week_json"
    }

    public var workingWeek: WorkingWeek {
        get { WorkingWeek.fromJSONString(workingWeekJson) }
        set { workingWeekJson = newValue.toJSONString() }
    }

    public init(
        id: String = UUID().uuidString,
        projectId: String,
        name: String = "Standart",
        isBaseCalendar: Bool = true,
        baseCalendarId: String? = nil,
        workingWeek: WorkingWeek = .standard
    ) {
        self.id = id
        self.projectId = projectId
        self.name = name
        self.isBaseCalendar = isBaseCalendar
        self.baseCalendarId = baseCalendarId
        self.workingWeekJson = workingWeek.toJSONString()
    }
}

public struct CalendarException: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "calendar_exceptions"

    public var id: String
    public var calendarId: String
    public var name: String
    public var startDate: Int64
    public var endDate: Int64
    public var isWorking: Bool
    public var workingIntervalsJson: String?

    public enum CodingKeys: String, CodingKey {
        case id
        case calendarId = "calendar_id"
        case name
        case startDate = "start_date"
        case endDate = "end_date"
        case isWorking = "is_working"
        case workingIntervalsJson = "working_intervals_json"
    }

    public init(
        id: String = UUID().uuidString,
        calendarId: String,
        name: String,
        startDate: Int64,
        endDate: Int64,
        isWorking: Bool = false,
        workingIntervalsJson: String? = nil
    ) {
        self.id = id
        self.calendarId = calendarId
        self.name = name
        self.startDate = startDate
        self.endDate = endDate
        self.isWorking = isWorking
        self.workingIntervalsJson = workingIntervalsJson
    }
}
