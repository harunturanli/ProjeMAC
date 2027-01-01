import Foundation
import GRDB

public struct Project: Codable, Equatable, Identifiable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "projects"

    public var id: String
    public var parentProjectId: String?
    public var name: String
    public var description: String?
    /// Shown on documents for the customer
    public var customerName: String?
    public var startDate: Int64
    public var finishDate: Int64?
    public var statusDate: Int64?
    public var defaultCalendarId: String
    public var currencyCode: String
    /// Length of a working day, which "1g" stands for; can be a fraction such as 7.5
    public var hoursPerDay: Double
    public var hoursPerWeek: Double
    public var daysPerMonth: Int
    public var scheduleFromStart: Bool
    public var createdAt: Int64
    public var updatedAt: Int64

    public var minutesPerDay: Int { Self.minutesPerDay(hours: hoursPerDay) }

    /// Never zero, and never too large to count with.
    static func minutesPerDay(hours: Double) -> Int {
        hours.isFinite ? max(1, Int((min(max(hours, 0), ImportLimits.maxHours) * 60).rounded())) : 480
    }

    public enum CodingKeys: String, CodingKey {
        case id
        case parentProjectId = "parent_project_id"
        case name
        case description
        case customerName = "customer_name"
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
        customerName: String? = nil,
        startDate: Int64,
        finishDate: Int64? = nil,
        statusDate: Int64? = nil,
        defaultCalendarId: String,
        currencyCode: String = "TRY",
        hoursPerDay: Double = 8,
        hoursPerWeek: Double = 40,
        daysPerMonth: Int = 20,
        scheduleFromStart: Bool = true,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970),
        updatedAt: Int64 = Int64(Date().timeIntervalSince1970)
    ) {
        self.id = id
        self.parentProjectId = parentProjectId
        self.name = name
        self.description = description
        self.customerName = customerName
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
