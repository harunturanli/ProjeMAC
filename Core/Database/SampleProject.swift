import Foundation

/// Example content that is only loaded when the user asks for it: an ERP rollout combined with an office move.
/// Dates come from the scheduler; dated constraints are counted in working days from the project start.
public struct SampleProject: Sendable {
    public static var name: String { L("ERP Geçişi ve Ofis Taşınması") }

    public let tasks: [TaskItem]
    public let dependencies: [TaskDependency]
    public let resources: [ResourceItem]
    public let assignments: [ResourceAssignment]

    private struct Row {
        let level: Int
        let name: String
        var type: TaskType = .task
        var days = 0.0
        /// Row numbers as typed in the table
        var after = ""
        var percent = 0.0
        var cost = 0.0
        /// Index into the resources and how much of it
        var uses: (resource: Int, units: Double)?
        /// For the finish constraints the date is the end of that working day
        var limit: (type: ConstraintType, workday: Int)?
        /// Scheduled manually on this working day
        var fixedDay: Int?
        var notes: String?
    }

    private static var rows: [Row] { [
        Row(level: 0, name: L("Proje Yönetimi"), type: .summary),
        Row(level: 1, name: L("Proje başlatma ve sözleşme"), days: 3, percent: 100, cost: 15_000, uses: (0, 1)),
        Row(level: 1, name: L("Paydaş analizi"), days: 2, after: "2", percent: 100, uses: (0, 1)),
        Row(level: 1, name: L("Proje planının onayı"), days: 1, after: "3", percent: 100, uses: (0, 0.5)),
        Row(level: 1, name: L("Başlangıç onayı"), type: .milestone, after: "4", percent: 100),
        Row(level: 0, name: L("Analiz"), type: .summary),
        Row(level: 1, name: L("Süreç analizi"), type: .summary),
        Row(level: 2, name: L("Finans süreçleri"), days: 5, after: "5", percent: 80, uses: (1, 1)),
        Row(level: 2, name: L("Satınalma süreçleri"), days: 4, after: "8SS+2g", percent: 50, uses: (1, 1)),
        Row(level: 2, name: L("Üretim ve lojistik süreçleri"), days: 6, after: "8SS+2g", percent: 25, uses: (1, 1)),
        Row(level: 1, name: L("Veri envanteri"), days: 3, after: "10FF+1g"),
        Row(level: 1, name: L("Analiz dokümanı"), days: 4, after: "8,9,10", uses: (1, 2)),
        Row(level: 1, name: L("Analiz onayı"), type: .milestone, after: "11,12"),
        Row(level: 0, name: L("Tasarım"), type: .summary),
        Row(level: 1, name: L("Sistem mimarisi"), days: 5, after: "13", uses: (2, 1)),
        Row(level: 1, name: L("Arayüz tasarımı"), days: 6, after: "15SS+2g"),
        Row(level: 1, name: L("Entegrasyon tasarımı"), days: 1.5, after: "15"),
        Row(level: 1, name: L("Güvenlik tasarımı"), days: 1.5, after: "15FS-1g"),
        Row(level: 1, name: L("Tasarım onayı"), type: .milestone, after: "16,17,18"),
        Row(level: 0, name: L("Geliştirme"), type: .summary),
        Row(
            level: 1, name: L("Backend geliştirme"), days: 15, after: "19", uses: (2, 2),
            notes: L("Servisler: stok, cari, fatura.\nRisk: API sözleşmesinin gecikmesi.")
        ),
        Row(level: 1, name: L("Frontend geliştirme"), days: 15, after: "21SS+5g", uses: (2, 1)),
        Row(level: 1, name: L("Entegrasyonlar"), days: 10, after: "21SS+8g", uses: (2, 1)),
        Row(level: 1, name: L("Rapor modülü"), days: 8, after: "21FF+2g", uses: (2, 1)),
        Row(level: 1, name: L("Veri göçü araçları"), days: 5, after: "19", uses: (2, 0.5), limit: (.ALAP, 0)),
        Row(level: 1, name: L("Kod tamamlandı"), type: .milestone, after: "21,22,23,24,25"),
        Row(level: 0, name: L("Test"), type: .summary),
        Row(level: 1, name: L("Test ortamı kurulumu"), days: 2, after: "29SF"),
        Row(level: 1, name: L("Entegrasyon testi"), days: 8, after: "26", uses: (3, 1)),
        Row(level: 1, name: L("Performans testi"), days: 3, after: "29SS+3g", uses: (3, 1)),
        Row(level: 1, name: L("Kullanıcı kabul testi"), days: 5, after: "29", uses: (3, 1)),
        Row(level: 1, name: L("Test onayı"), type: .milestone, after: "30,31"),
        Row(level: 0, name: L("Taşınma ve Altyapı"), type: .summary),
        Row(level: 1, name: L("Sunucu alımı"), days: 10, cost: 250_000, limit: (.SNET, 20)),
        Row(level: 1, name: L("Kablolama"), days: 12, after: "34", uses: (4, 2400), limit: (.FNLT, 46)),
        Row(level: 1, name: L("Ofis taşıma"), days: 2, after: "35", uses: (5, 1), limit: (.MSO, 90)),
        Row(level: 1, name: L("Eğitim salonu hazırlığı"), days: 1, limit: (.MFO, 91)),
        Row(level: 1, name: L("Lisans yenileme"), days: 2, cost: 48_000, limit: (.SNLT, 10)),
        Row(level: 0, name: L("Yayına Alma"), type: .summary),
        Row(level: 1, name: L("Kullanıcı eğitimi"), days: 5, after: "32,36"),
        Row(level: 1, name: L("Geçiş provası"), days: 0.5, after: "40"),
        Row(level: 1, name: L("Canlıya geçiş"), days: 1, after: "41", limit: (.FNET, 108)),
        Row(level: 1, name: L("Yönetim kurulu sunumu"), days: 1, uses: (0, 1), fixedDay: 106),
        Row(level: 1, name: L("Canlı kullanım"), type: .milestone, after: "42"),
        Row(level: 1, name: L("Hypercare desteği"), days: 20, after: "44"),
        Row(level: 1, name: L("Proje kapanışı"), type: .milestone, after: "45")
    ] }

    public init(projectId: String, startDate: Int64, calendar: CalendarCalculator) {
        let rows = Self.rows
        let resources = [
            ResourceItem(projectId: projectId, name: L("Proje Yöneticisi"), initials: L("PY"), standardRate: 1250),
            ResourceItem(projectId: projectId, name: L("İş Analisti Ekibi"), initials: L("İA"), maxUnits: 2, standardRate: 900),
            ResourceItem(projectId: projectId, name: L("Yazılım Ekibi"), initials: L("YE"), maxUnits: 3, standardRate: 1100),
            ResourceItem(projectId: projectId, name: L("Test Uzmanı"), initials: L("TU"), standardRate: 750, costPerUse: 500),
            ResourceItem(projectId: projectId, name: L("Cat6 kablo (m)"), initials: L("CK"), resourceType: .material, standardRate: 18.75, costPerUse: 1000),
            ResourceItem(projectId: projectId, name: L("Nakliye firması"), initials: L("NF"), resourceType: .cost, standardRate: 85_000)
        ]

        /// Start of working day `number`, counted from 0 at the project start
        var workdays: [Int64] = []
        func workday(_ number: Int) -> Int64 {
            while workdays.count <= number {
                let from = workdays.last.map { Self.midnight(after: $0) } ?? startDate
                workdays.append(calendar.nextWorkingStart(from: from))
            }
            return workdays[number]
        }

        var tasks: [TaskItem] = []
        var dependencies: [TaskDependency] = []
        var assignments: [ResourceAssignment] = []
        var parents: [String] = []
        for (i, row) in rows.enumerated() {
            parents.removeLast(parents.count - row.level)
            let start = row.fixedDay.map(workday) ?? startDate
            let limit = row.limit?.type ?? .ASAP
            let limitDate: Int64? = switch limit {
            case .ASAP, .ALAP: nil
            case .FNET, .FNLT, .MFO: row.limit.map { calendar.previousWorkingEnd(from: Self.midnight(after: workday($0.workday))) }
            case .SNET, .SNLT, .MSO: row.limit.map { workday($0.workday) }
            }
            let task = TaskItem(
                projectId: projectId,
                parentId: parents.last,
                outlineLevel: row.level,
                sortOrder: i,
                name: row.name,
                notes: row.notes,
                taskType: row.type,
                schedulingMode: row.fixedDay == nil ? .auto : .manual,
                durationMinutes: Int(row.days * 480),
                startDate: start,
                endDate: start,
                constraintType: limit,
                constraintDate: limitDate,
                percentComplete: row.percent,
                fixedCost: row.cost
            )
            if row.type == .summary { parents.append(task.id) }
            tasks.append(task)
            if let uses = row.uses {
                assignments.append(ResourceAssignment(taskId: task.id, resourceId: resources[uses.resource].id, units: uses.units))
            }
        }
        // A link can point to a later row, so they follow once all tasks exist
        for (i, row) in rows.enumerated() {
            dependencies += DurationAndPredecessorParser.parsePredecessors(row.after).map {
                TaskDependency(
                    projectId: projectId, predecessorId: tasks[$0.rowNumber - 1].id, successorId: tasks[i].id,
                    type: $0.type, lagMinutes: $0.lagMinutes
                )
            }
        }
        self.tasks = tasks
        self.dependencies = dependencies
        self.resources = resources
        self.assignments = assignments
    }

    private static func midnight(after epoch: Int64) -> Int64 { (epoch / 86_400 + 1) * 86_400 }
}
