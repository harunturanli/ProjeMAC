import Foundation
import GRDB

private extension JSONEncoder {
    /// Equal values give equal texts; without it the order of the keys varies.
    static var stable: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return encoder
    }
}

public struct WorkingInterval: Codable, Equatable, Sendable {
    public var start: String // "HH:mm"
    public var end: String   // "HH:mm"

    public init(start: String, end: String) {
        self.start = start
        self.end = end
    }

    /// Minutes since midnight; "24:00" is the end of the day.
    public init(startMinute: Int, endMinute: Int) {
        func text(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
        self.init(start: text(startMinute), end: text(endMinute))
    }

    /// Nil when the texts are not times or the end is not after the start.
    public var minutes: (start: Int, end: Int)? {
        func parse(_ text: String) -> Int? {
            let parts = text.split(separator: ":").map { Int($0) }
            guard parts.count == 2, let h = parts[0], let m = parts[1], (0...24).contains(h), (0..<60).contains(m), h * 60 + m <= 1440 else { return nil }
            return h * 60 + m
        }
        guard let s = parse(start), let e = parse(end), e > s else { return nil }
        return (s, e)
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

    /// Monday to Sunday
    public var days: [[WorkingInterval]] {
        get { [mon, tue, wed, thu, fri, sat, sun] }
        set {
            guard newValue.count == 7 else { return }
            (mon, tue, wed, thu) = (newValue[0], newValue[1], newValue[2], newValue[3])
            (fri, sat, sun) = (newValue[4], newValue[5], newValue[6])
        }
    }

    public static func minutes(in day: [WorkingInterval]) -> Int {
        day.reduce(0) { $0 + ($1.minutes.map { $0.end - $0.start } ?? 0) }
    }

    /// The day length that occurs most often, so a short Saturday does not change what "1g" means.
    public var typicalDay: [WorkingInterval] {
        let working = days.filter { Self.minutes(in: $0) > 0 }
        func count(_ day: [WorkingInterval]) -> Int { working.filter { Self.minutes(in: $0) == Self.minutes(in: day) }.count }
        return working.reversed().max { (count($0), Self.minutes(in: $0)) < (count($1), Self.minutes(in: $1)) } ?? []
    }

    public var typicalDayMinutes: Int { Self.minutes(in: typicalDay) }

    public func toJSONString() -> String {
        guard let data = try? JSONEncoder.stable.encode(self),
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
        name: String = L("Standart"),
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

/// - `isWorking`, no intervals: an extra working day with the usual hours
/// - `isWorking` with intervals: a day with exactly these hours
/// - not working, no intervals: a holiday
/// - not working with intervals: a partial holiday; the usual hours count only within the intervals,
///   so a half day on a weekend stays free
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

    public var intervals: [WorkingInterval]? {
        get { workingIntervalsJson.flatMap { try? JSONDecoder().decode([WorkingInterval].self, from: Data($0.utf8)) } }
        set { workingIntervalsJson = newValue.flatMap { try? JSONEncoder.stable.encode($0) }.map { String(decoding: $0, as: UTF8.self) } }
    }
}
