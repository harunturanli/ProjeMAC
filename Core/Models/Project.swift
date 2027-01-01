import Foundation
import GRDB

public struct Project: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "projects"

    public var id: String
    public var parentProjectId: String?
    public var name: String
    public var description: String?
    public var startDate: Int64
    public var finishDate: Int64?
    public var statusDate: Int64?
    public var defaultCalendarId: String
    public var currencyCode: String
    public var hoursPerDay: Int
    public var hoursPerWeek: Int
    public var daysPerMonth: Int
    public var scheduleFromStart: Bool
    public var createdAt: Int64
    public var updatedAt: Int64

    public enum CodingKeys: String, CodingKey {
        case id
        case parentProjectId = "parent_project_id"
        case name
        case description
        case startDate = "start_date"
        case finishDate = "finish_date"
        case statusDate = "status_date"
        case defaultCalendarId = "default_calendar_id"
        case currencyCode = "currency_code"
        case hoursPerDay = "hours_per_day"
        case hoursPerWeek = "hours_per_week"
        case daysPerMonth = "days_per_month"
        case scheduleFromStart = "schedule_from_start"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = UUID().uuidString,
        parentProjectId: String? = nil,
        name: String,
        description: String? = nil,
        startDate: Int64,
        finishDate: Int64? = nil,
        statusDate: Int64? = nil,
        defaultCalendarId: String,
        currencyCode: String = "TRY",
        hoursPerDay: Int = 8,
        hoursPerWeek: Int = 40,
        daysPerMonth: Int = 20,
        scheduleFromStart: Bool = true,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970),
        updatedAt: Int64 = Int64(Date().timeIntervalSince1970)
    ) {
        self.id = id
        self.parentProjectId = parentProjectId
        self.name = name
        self.description = description
        self.startDate = startDate
        self.finishDate = finishDate
        self.statusDate = statusDate
        self.defaultCalendarId = defaultCalendarId
        self.currencyCode = currencyCode
        self.hoursPerDay = hoursPerDay
        self.hoursPerWeek = hoursPerWeek
        self.daysPerMonth = daysPerMonth
        self.scheduleFromStart = scheduleFromStart
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
