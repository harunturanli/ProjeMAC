import Foundation
import GRDB
@testable import ProjeMACCore

extension ProjectTemplateFactory {
    /// Testlerin örnek projesi: bir faz, iki görev, bir kilometre taşı ve bir kaynak. Uygulamada yer almaz.
    static func seedStarterProject(in db: DatabaseManager, name: String = "Yeni Proje") throws -> Project {
        let project = try createEmptyProject(in: db, name: name)
        let projectId = project.id
        let startEpoch = project.startDate
        let daySeconds: Int64 = 86_400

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
            for t in tasks { try t.insert(dbConn) }
            for d in deps { try d.insert(dbConn) }
            try r1.insert(dbConn)
        }
        return project
    }
}
