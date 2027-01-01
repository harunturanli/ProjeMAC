import GRDB

/// Limits for what comes from files. They lie far beyond real projects and keep arithmetic from overflowing, which
/// would end the app, and a few bytes from filling the memory.
public enum ImportLimits {
    /// Seconds before and after 1970: about 300,000 years
    static let maxTime: Int64 = 10_000_000_000_000
    static let maxMinutes: Int64 = 1_000_000_000_000
    static let maxHours = 1_000_000.0
    static let maxUnits = 1_000_000_000_000.0
    /// Levels below the first that an import keeps; deeper tasks move up to the last one
    static let maxOutlineLevel = 100
    /// More generous, so that every project the app has saved can be opened again
    static let maxStoredLevel = 10_000

    public static let maxTextFile = 200 * 1024 * 1024
    public static let maxProjectFile = 1024 * 1024 * 1024
    public static let maxBackupFile = 4 * 1024 * 1024 * 1024
}

/// Looks at a project file before the app works with it. Everybody can have written the file.
enum ProjectFileCheck {
    static var unusable: UserError {
        UserError(L("Bu proje dosyası açılamıyor: içinde beklenmeyen içerik ya da geçersiz değerler var."))
    }

    /// The app has never created triggers or views; in a file they could change data behind the user's back.
    static func checkSchema(_ db: Database) throws {
        let hasForeign = try Bool.fetchOne(db, sql: """
            SELECT EXISTS(SELECT 1 FROM sqlite_master WHERE type IN ('trigger', 'view') OR sql LIKE 'CREATE VIRTUAL%')
            """) ?? false
        if hasForeign { throw unusable }
    }

    static func checkValues(_ db: Database) throws {
        let time = "BETWEEN -\(ImportLimits.maxTime) AND \(ImportLimits.maxTime)"
        let minutes = "BETWEEN -\(ImportLimits.maxMinutes) AND \(ImportLimits.maxMinutes)"
        let hours = "BETWEEN 0 AND \(ImportLimits.maxHours)"
        let units = "BETWEEN -\(ImportLimits.maxUnits) AND \(ImportLimits.maxUnits)"
        let level = "BETWEEN -\(ImportLimits.maxStoredLevel) AND \(ImportLimits.maxStoredLevel)"
        let rules: [(table: String, columns: [String], rule: String)] = [
            ("projects", ["start_date", "finish_date", "status_date"], time),
            ("projects", ["hours_per_day", "hours_per_week", "days_per_month"], hours),
            ("tasks", ["start_date", "end_date", "early_start", "early_finish", "late_start", "late_finish", "constraint_date", "actual_start", "actual_finish"], time),
            ("tasks", ["duration_minutes", "total_slack_minutes", "free_slack_minutes"], minutes),
            ("tasks", ["outline_level"], level),
            ("dependencies", ["lag_minutes"], minutes),
            ("calendar_exceptions", ["start_date", "end_date"], time),
            ("baseline_tasks", ["start_date", "end_date"], time),
            ("baseline_tasks", ["duration_minutes", "work_minutes"], minutes),
            ("resources", ["max_units"], units),
            ("assignments", ["units"], units)
        ]
        for (table, columns, rule) in rules {
            let isWrong = columns.map { "\($0) NOT \(rule)" }.joined(separator: " OR ")
            if try Bool.fetchOne(db, sql: "SELECT EXISTS(SELECT 1 FROM \(table) WHERE \(isWrong))") ?? false { throw unusable }
        }
    }
}
