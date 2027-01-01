import Foundation

public enum ProjectTemplateFactory {
    /// Creates a clean, realistic starter project inside the given DatabaseManager.
    public static func seedStarterProject(in db: DatabaseManager, name: String = "Yeni Proje") throws -> Project {
        let projectId = UUID().uuidString
        let calendarId = UUID().uuidString

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let today = cal.startOfDay(for: Date())
        let start9AM = cal.date(byAdding: .hour, value: 9, to: today) ?? today
        let startEpoch = Int64(start9AM.timeIntervalSince1970)
        let daySeconds: Int64 = 86_400

        let project = Project(
            id: projectId,
            name: name,
            description: "ProjeMAC yerel proje dosyası (.mproj)",
            startDate: startEpoch,
            defaultCalendarId: calendarId,
            currencyCode: "TRY"
        )

        let stdCalendar = WorkCalendar(
            id: calendarId,
            projectId: projectId,
            name: "Standart (TR)",
            isBaseCalendar: true,
            workingWeek: .standard
        )

        let phase1Id = UUID().uuidString
        let t1Id = UUID().uuidString
        let t2Id = UUID().uuidString
        let m1Id = UUID().uuidString

        let tasks: [TaskItem] = [
            TaskItem(
                id: phase1Id,
                projectId: projectId,
                parentId: nil,
                outlineLevel: 0,
                wbsCode: "1",
                sortOrder: 0,
                name: "Faz 1 — Planlama ve Analiz",
                taskType: .summary,
                durationMinutes: 2400,
                startDate: startEpoch,
                endDate: startEpoch + 5 * daySeconds
            ),
            TaskItem(
                id: t1Id,
                projectId: projectId,
                parentId: phase1Id,
                outlineLevel: 1,
                wbsCode: "1.1",
                sortOrder: 1,
                name: "Kapsam ve Gereksinim Belirleme",
                taskType: .task,
                durationMinutes: 960, // 2 gün
                startDate: startEpoch,
                endDate: startEpoch + 2 * daySeconds
            ),
            TaskItem(
                id: t2Id,
                projectId: projectId,
                parentId: phase1Id,
                outlineLevel: 1,
                wbsCode: "1.2",
                sortOrder: 2,
                name: "Teknik Mimari Tasarım",
                taskType: .task,
                durationMinutes: 1440, // 3 gün
                startDate: startEpoch + 2 * daySeconds,
                endDate: startEpoch + 5 * daySeconds
            ),
            TaskItem(
                id: m1Id,
                projectId: projectId,
                parentId: phase1Id,
                outlineLevel: 1,
                wbsCode: "1.3",
                sortOrder: 3,
                name: "Tasarım Onayı",
                taskType: .milestone,
                durationMinutes: 0,
                startDate: startEpoch + 5 * daySeconds,
                endDate: startEpoch + 5 * daySeconds
            )
        ]

        let deps: [TaskDependency] = [
            TaskDependency(projectId: projectId, predecessorId: t1Id, successorId: t2Id, type: .FS, lagMinutes: 0),
            TaskDependency(projectId: projectId, predecessorId: t2Id, successorId: m1Id, type: .FS, lagMinutes: 0)
        ]

        let r1 = ResourceItem(
            projectId: projectId,
            name: "Proje Yöneticisi",
            initials: "PY",
            resourceType: .work,
            maxUnits: 1.0,
            standardRate: 1200.0
        )

        try db.write { dbConn in
            try project.insert(dbConn)
            try stdCalendar.insert(dbConn)
            for t in tasks { try t.insert(dbConn) }
            for d in deps { try d.insert(dbConn) }
            try r1.insert(dbConn)
        }

        return project
    }
}
