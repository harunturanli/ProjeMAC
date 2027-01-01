import Foundation
@testable import ProjeMAC
@testable import ProjeMACCore

/// 12 satırlık küçük test projesi. Uygulamadaki örnek proje değildir; testler satır numaralarına dayanır.
struct SmallProject {
    let tasks: [TaskItem]
    let dependencies: [TaskDependency]
    let resources: [ResourceItem]
    let assignments: [ResourceAssignment]

    private struct Row {
        let name: String
        var type: TaskType = .task
        var days = 0
        var after: [Int] = []
        var percent = 0.0
        var resource: Int?
    }

    init(projectId: String, startDate: Int64) {
        let people = [("Proje Yöneticisi", "PY", 900.0), ("Yazılım Ekibi", "YE", 1200), ("Tasarım Ekibi", "TE", 1000), ("Test Ekibi", "TS", 800)]
        // `after` holds indices into this list
        let rows = [
            Row(name: "Planlama ve Analiz", type: .summary),
            Row(name: "Kapsam ve gereksinimler", days: 3, percent: 50, resource: 0),
            Row(name: "Teknik mimari", days: 3, after: [1], resource: 1),
            Row(name: "Tasarım onayı", type: .milestone, after: [2]),
            Row(name: "Geliştirme", type: .summary),
            Row(name: "Veri modeli", days: 3, after: [3], resource: 1),
            Row(name: "Arayüz tasarımı", days: 2, after: [3], resource: 2),
            Row(name: "Uygulama geliştirme", days: 5, after: [5, 6], resource: 1),
            Row(name: "Kullanım kılavuzu", days: 3, after: [6], resource: 0),
            Row(name: "Test ve Yayın", type: .summary),
            Row(name: "Sistem testleri", days: 3, after: [7], resource: 3),
            Row(name: "Yayın", type: .milestone, after: [8, 10])
        ]

        let resources = people.map {
            ResourceItem(projectId: projectId, name: $0.0, initials: $0.1, standardRate: $0.2)
        }
        var tasks: [TaskItem] = []
        var dependencies: [TaskDependency] = []
        var assignments: [ResourceAssignment] = []
        var phaseId: String?
        for (i, row) in rows.enumerated() {
            let isPhase = row.type == .summary
            let task = TaskItem(
                projectId: projectId,
                parentId: isPhase ? nil : phaseId,
                outlineLevel: isPhase ? 0 : 1,
                sortOrder: i,
                name: row.name,
                taskType: row.type,
                durationMinutes: row.days * 480,
                startDate: startDate,
                endDate: startDate,
                percentComplete: row.percent
            )
            if isPhase { phaseId = task.id }
            tasks.append(task)
            dependencies += row.after.map {
                TaskDependency(projectId: projectId, predecessorId: tasks[$0].id, successorId: task.id, type: .FS, lagMinutes: 0)
            }
            if let r = row.resource {
                assignments.append(ResourceAssignment(taskId: task.id, resourceId: resources[r].id))
            }
        }
        self.tasks = tasks
        self.dependencies = dependencies
        self.resources = resources
        self.assignments = assignments
    }
}

extension ProjectViewModel {
    /// Boş projeyi küçük test projesiyle doldurur; tek geri alma adımıdır.
    func loadSmallProject() {
        guard tasks.isEmpty else { return }
        recordUndo("Test Projesi")
        let small = SmallProject(projectId: project.id, startDate: project.startDate)
        tasks = small.tasks
        dependencies = small.dependencies
        resources += small.resources
        assignments = small.assignments
        selectedTaskId = tasks.first?.id
        Task { await rescheduleAndPersist() }
    }
}
