import Foundation

public enum ProjectTemplateFactory {
    public static var defaultName: String { L("Yeni Proje") }

    /// True for a project that still has the name it was created with, in any language.
    public static func isDefaultName(_ name: String) -> Bool { LocalizedText.allLanguages("Yeni Proje").contains(name) }

    /// Creates a project without tasks or resources, as a new user should see it.
    public static func createEmptyProject(in db: DatabaseManager, name: String = defaultName) throws -> Project {
        let projectId = UUID().uuidString
        let calendarId = UUID().uuidString

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let today = cal.startOfDay(for: Date())
        let start9AM = cal.date(byAdding: .hour, value: 9, to: today) ?? today
        let startEpoch = Int64(start9AM.timeIntervalSince1970)

        let project = Project(
            id: projectId,
            name: name,
            description: L("ProjeMAC yerel proje dosyası (.mproj)"),
            startDate: startEpoch,
            defaultCalendarId: calendarId,
            currencyCode: "TRY"
        )

        let stdCalendar = WorkCalendar(
            id: calendarId,
            projectId: projectId,
            name: L("Standart (TR)"),
            isBaseCalendar: true,
            workingWeek: .standard
        )

        try db.write { dbConn in
            try project.insert(dbConn)
            try stdCalendar.insert(dbConn)
        }

        return project
    }
}
