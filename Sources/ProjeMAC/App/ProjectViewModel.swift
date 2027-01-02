import AppKit
import Foundation
import PDFKit
import ProjeMACCore
import SwiftUI

public enum RibbonTab: String, CaseIterable, Identifiable {
    case task = "Görev"
    case resource = "Kaynak"
    case project = "Proje"
    case view = "Görünüm"
    case format = "Biçim"
    case dashboard = "Dashboard"
    public var id: String { rawValue }
    public var title: String { L(key: rawValue) }
}

public enum ActiveWorkspaceView: String, CaseIterable, Identifiable {
    case gantt = "Gantt Şeması"
    case trackingGantt = "Tracking Gantt"
    case resourceSheet = "Kaynak Sayfası"
    public var id: String { rawValue }
    public var title: String { L(key: rawValue) }
}

public enum GanttZoomLevel: String, CaseIterable, Identifiable {
    case day = "Gün"
    case week = "Hafta"
    case month = "Ay"
    case quarter = "Çeyrek"
    case year = "Yıl"

    public var id: String { rawValue }
    public var title: String { L(key: rawValue) }

    /// Pixels per calendar day
    public var pixelsPerDay: CGFloat {
        switch self {
        case .day: return 24
        case .week: return 18
        case .month: return 8
        case .quarter: return 3.5
        case .year: return 1.5
        }
    }
}

public enum TaskFilterMode: String, CaseIterable, Identifiable {
    case all = "Tümü"
    case critical = "Kritik Görevler"
    case incomplete = "Tamamlanmamışlar"
    case milestones = "Kilometre Taşları"
    public var id: String { rawValue }
    public var title: String { L(key: rawValue) }
}

@MainActor
public final class ProjectViewModel: ObservableObject {
    public let document: ProjectDocument
    private let taskRepo: TaskRepository
    private let resourceRepo: ResourceRepository
    private let calendarRepo: CalendarRepository
    private let baselineRepo: BaselineRepository
    private let stateRepo: ProjectStateRepository
    private let scheduler = SchedulingEngine()

    @Published public var project: Project
    @Published public var tasks: [TaskItem] = []
    @Published public var dependencies: [TaskDependency] = []
    @Published public var resources: [ResourceItem] = []
    @Published public var assignments: [ResourceAssignment] = []
    @Published public var calendars: [WorkCalendar] = [] {
        didSet { cachedCalculator = nil }
    }
    @Published public var calendarExceptions: [CalendarException] = [] {
        didSet { cachedCalculator = nil }
    }
    /// Days off of single resources; `calendarId` is the one of the resource.
    @Published public var resourceLeaves: [CalendarException] = []
    @Published public var baselineTasks: [BaselineTask] = []
    private var baseline: Baseline?
    @Published public var variances: [String: TaskVariance] = [:]
    @Published public var violations: [ScheduleViolation] = []
    @Published public var overloads: [ResourceOverload] = []
    @Published public internal(set) var isLeveling = false
    @Published public var lastScheduleMs: Double = 0

    // UI State
    @Published public var selectedRibbonTab: RibbonTab = .task
    @Published public var isRibbonCollapsed: Bool = false
    @Published public var activeView: ActiveWorkspaceView = .gantt {
        // Whoever asks for a view wants to see it, not the dashboard
        didSet { if showsDashboard { selectedRibbonTab = .task } }
    }
    @Published public var zoomLevel: GanttZoomLevel = .day
    @Published public var filterMode: TaskFilterMode = .all
    /// The task shown in the inspector. Setting it selects only this task; see `select(_:primary:)`.
    @Published public var selectedTaskId: String? {
        didSet { selectedTaskIds = selectedTaskId.map { [$0] } ?? [] }
    }
    @Published public internal(set) var selectedTaskIds: Set<String> = []
    /// Replaced in tests, which must not touch the user's clipboard.
    var pasteboard: NSPasteboard = .general
    @Published public var inspectorOpen: Bool = true
    @Published public var commandPaletteOpen: Bool = false
    @Published public var projectSettingsOpen: Bool = false
    @Published public var customerInfoOpen = false
    @Published public internal(set) var logos = ProjectLogos()
    @Published public internal(set) var region = RegionalSettings()
    /// How this project writes dates, numbers and money
    public var formats: RegionalFormat { RegionalFormat(region) }
    var companyStore = CompanyProfileStore()
    @Published public var calendarSettingsOpen: Bool = false
    @Published public var holidaysOpen: Bool = false
    @Published public var toastMessage: String?

    // Format flags
    @Published public var highlightCriticalPath: Bool = true
    @Published public var showSlackBars: Bool = true
    @Published public var showBaselineBars: Bool = true
    @Published public var showWBSCodes: Bool = true
    @Published public var showTodayLine: Bool = true

    // Synchronized vertical scroll offset between WBS table and Gantt canvas
    @Published public var syncedScrollY: CGFloat = 0

    public let undoManager = CommandUndoManager()
    let pendingText = PendingText()
    /// Duration and progress tasks had before they became summaries, for when they lose their subtasks again
    private var ownValues: [String: (duration: Int, percent: Double)] = [:]

    /// Called after a user change has been written to the database, so the document can be marked as edited.
    var onUserChange: (() -> Void)? {
        didSet { notifyUserChangeIfNeeded() }
    }
    private var hasUnreportedUserChange = false
    /// False when the file could not be read completely; saving then would delete what was not loaded.
    private var isFullyLoaded = false

    public init(document: ProjectDocument) {
        self.document = document
        self.taskRepo = TaskRepository(db: document.database)
        self.resourceRepo = ResourceRepository(db: document.database)
        self.calendarRepo = CalendarRepository(db: document.database)
        self.baselineRepo = BaselineRepository(db: document.database)
        self.stateRepo = ProjectStateRepository(db: document.database)

        if let p = try? taskRepo.fetchProject(id: document.projectId) {
            self.project = p
        } else {
            self.project = Project(name: L("Yeni Proje"), startDate: Int64(Date().timeIntervalSince1970), defaultCalendarId: "")
        }
        loadFromDatabase()
        Task { await rescheduleAndPersist() }
    }

    /// The rows on screen: the filter applied, without what is below collapsed summary tasks.
    public var visibleTasks: [TaskItem] { Self.withoutCollapsedRows(filteredTasks) }

    /// Used for exports, which should not lose tasks because a summary is collapsed.
    public var filteredTasks: [TaskItem] {
        switch filterMode {
        case .all: return tasks
        case .critical: return tasks.filter { $0.isCritical || $0.taskType == .summary }
        case .incomplete: return tasks.filter { $0.percentComplete < 100.0 }
        case .milestones: return tasks.filter { $0.taskType == .milestone || $0.taskType == .summary }
        }
    }

    /// True when the task is highlighted as part of the critical path.
    public func showsAsCritical(_ task: TaskItem) -> Bool {
        highlightCriticalPath && task.isCritical && task.taskType != .summary
    }

    public var selectedTask: TaskItem? {
        guard let id = selectedTaskId else { return nil }
        return tasks.first(where: { $0.id == id })
    }

    public var activeCalendarCalculator: CalendarCalculator {
        if let calculator = cachedCalculator { return calculator }
        let calculator = CalendarCalculator(workingWeek: activeCalendar?.workingWeek ?? .standard, exceptions: calendarExceptions)
        cachedCalculator = calculator
        return calculator
    }
    private var cachedCalculator: CalendarCalculator?

    public func rowNumberMap() -> [String: Int] {
        Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0 + 1) })
    }

    public func showToast(_ message: String) {
        toastMessage = message
        Task {
            // Long messages need more time to read
            try? await Task.sleep(for: .seconds(max(2.2, Double(message.count) * 0.06)))
            if toastMessage == message { toastMessage = nil }
        }
    }

    public func loadFromDatabase() {
        let pid = project.id
        do {
            guard let p = try taskRepo.fetchProject(id: pid) else { throw CocoaError(.fileReadCorruptFile) }
            project = p
            tasks = try taskRepo.fetchTasks(projectId: pid)
            dependencies = try taskRepo.fetchDependencies(projectId: pid)
            resources = try resourceRepo.fetchResources(projectId: pid)
            assignments = try resourceRepo.fetchAllAssignments(projectId: pid)
            calendars = try calendarRepo.fetchCalendars(projectId: pid)
            calendarExceptions = try activeCalendar.map { try calendarRepo.fetchExceptions(calendarId: $0.id) } ?? []
            resourceLeaves = try calendars.filter { $0.id != activeCalendar?.id }
                .flatMap { try calendarRepo.fetchExceptions(calendarId: $0.id) }
            baseline = try baselineRepo.fetchBaselines(projectId: pid).first { $0.slotNumber == 0 }
            baselineTasks = try baseline.map { try baselineRepo.fetchBaselineTasks(baselineId: $0.id) } ?? []
            logos = try stateRepo.fetchLogos(projectId: pid)
            region = try stateRepo.fetchRegion(projectId: pid)
            isFullyLoaded = true
        } catch {
            isFullyLoaded = false
            showToast(L("Proje tam okunamadı, değişiklikler kaydedilmeyecek: \(UserMessage.text(for: error))"))
        }
        if selectedTaskId == nil {
            selectedTaskId = tasks.first?.id
        }
    }

    func markUserChange() { hasUnreportedUserChange = true }

    func recordUndo(_ label: String) {
        undoManager.pushUndo(snapshot: currentSnapshot(label))
        hasUnreportedUserChange = true
    }

    private func currentSnapshot(_ label: String = "") -> ProjectSnapshot {
        ProjectSnapshot(
            tasks: tasks,
            dependencies: dependencies,
            resources: resources,
            assignments: assignments,
            project: project,
            calendars: calendars,
            calendarExceptions: calendarExceptions,
            resourceLeaves: resourceLeaves,
            baseline: baseline,
            baselineTasks: baselineTasks,
            logos: logos,
            region: region,
            label: label
        )
    }

    private func restore(_ snapshot: ProjectSnapshot) {
        // Collapsing is not an undo step, so undoing something else must not change it
        let collapsed = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.isCollapsed) })
        tasks = snapshot.tasks.map { task in
            var task = task
            task.isCollapsed = collapsed[task.id] ?? task.isCollapsed
            return task
        }
        dependencies = snapshot.dependencies
        resources = snapshot.resources
        assignments = snapshot.assignments
        if let p = snapshot.project { project = p }
        if let l = snapshot.logos, l != logos { logos = l }
        if let r = snapshot.region, r != region { region = r }
        if let c = snapshot.calendars, c != calendars { calendars = c }
        if let e = snapshot.calendarExceptions, e != calendarExceptions { calendarExceptions = e }
        if let l = snapshot.resourceLeaves, l != resourceLeaves { resourceLeaves = l }
        if let rows = snapshot.baselineTasks {
            baseline = snapshot.baseline
            if rows != baselineTasks { baselineTasks = rows }
        }
        let kept = selectedTaskIds.intersection(tasks.map(\.id))
        if kept.isEmpty { selectedTaskId = tasks.first?.id } else { select(kept, primary: selectedTaskId) }
        selectVisibleAncestor()
        hasUnreportedUserChange = true
    }

    private func notifyUserChangeIfNeeded() {
        guard hasUnreportedUserChange, let onUserChange else { return }
        hasUnreportedUserChange = false
        onUserChange()
    }

    public func performUndo() {
        guard let prev = undoManager.undo(current: currentSnapshot()) else { return }
        restore(prev)
        Task { await rescheduleAndPersist() }
        showToast(L("Geri alındı"))
    }

    public func performRedo() {
        guard let next = undoManager.redo(current: currentSnapshot()) else { return }
        restore(next)
        Task { await rescheduleAndPersist() }
        showToast(L("Yinelendi"))
    }

    public func rescheduleAndPersist() async {
        var calc: CalendarCalculator
        var input: [TaskItem]
        var res: ScheduleResult
        repeat {
            recomputeTaskCosts()
            calc = activeCalendarCalculator
            input = tasks
            res = await scheduler.schedule(
                project: project,
                tasks: input,
                dependencies: dependencies,
                calendar: calc
            )
            // The user may have edited tasks during the await; applying this result would undo that edit.
        } while tasks != input
        apply(res, calendar: calc)
    }

    /// Calculates and writes everything at once, before the file is saved or closed.
    func saveNow() {
        recomputeTaskCosts()
        let calendar = activeCalendarCalculator
        apply(SchedulingEngine.compute(project: project, tasks: tasks, dependencies: dependencies, calendar: calendar), calendar: calendar)
    }

    private func apply(_ res: ScheduleResult, calendar calc: CalendarCalculator) {
        tasks = res.tasks
        violations = res.violations
        let newOverloads = ResourceLoadEngine.overloads(tasks: tasks, resources: resources, assignments: assignments, calendar: calc, leaves: leavesByResource)
        if newOverloads != overloads { overloads = newOverloads }
        lastScheduleMs = res.durationMs
        project.finishDate = res.projectFinishDate
        project.updatedAt = Int64(Date().timeIntervalSince1970)
        variances = BaselineEngine.computeVariances(tasks: tasks, baselineTasks: baselineTasks, calendar: calc)

        do {
            try persist()
        } catch {
            showToast(L("Değişiklikler kaydedilemedi: \(UserMessage.text(for: error))"))
        }
        notifyUserChangeIfNeeded()
    }

    private func persist() throws {
        guard isFullyLoaded else { throw CocoaError(.fileReadCorruptFile) }
        try stateRepo.save(
            project: project,
            tasks: tasks,
            dependencies: dependencies,
            resources: resources,
            assignments: assignments,
            baselineTasks: baselineTasks,
            calendars: calendars,
            calendarExceptions: calendarExceptions + resourceLeaves,
            baselines: baseline.map { [$0] } ?? [],
            logos: logos,
            region: region
        )
    }

    // MARK: Project Settings

    /// Automatically scheduled tasks follow a new start date; manual tasks and constraint dates stay.
    /// Nil leaves the region and the working week as they are.
    public func updateProjectSettings(
        name: String, startDate: Int64, currencyCode: String, region newRegion: RegionalSettings? = nil, week: WorkingWeek? = nil
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var updated = project
        if !trimmed.isEmpty { updated.name = trimmed }
        updated.startDate = startDate
        updated.currencyCode = currencyCode
        let newRegion = newRegion ?? region
        let newWeek = week == activeCalendar?.workingWeek ? nil : week
        guard updated != project || newRegion != region || newWeek != nil else { return }
        recordUndo(L("Proje Ayarları"))
        project = updated
        region = newRegion
        if let newWeek { replaceWeek(newWeek) }
        Task { await rescheduleAndPersist() }
    }

    // MARK: Resources & Cost Rollup

    /// Changes many tasks at once. Each change of the published array copies all of it, which makes a loop over a large
    /// project take seconds.
    func changeTasks(_ change: (inout [TaskItem]) -> Void) {
        var changed = tasks
        change(&changed)
        if changed != tasks { tasks = changed }
    }

    public func recomputeTaskCosts() {
        var assignments = assignments
        let resMap = Dictionary(uniqueKeysWithValues: resources.map { ($0.id, $0) })
        let durations = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.durationMinutes) })
        var costByTask: [String: Double] = [:]
        for i in assignments.indices {
            guard let r = resMap[assignments[i].resourceId], let duration = durations[assignments[i].taskId] else { continue }
            let units = assignments[i].units
            let cost = r.cost(durationMinutes: duration, units: units)
            // Keep the stored work and cost in step with the current task duration.
            assignments[i].workMinutes = r.resourceType == .work ? Int(min(Double(duration) * units, 1e15).rounded()) : 0
            assignments[i].plannedCost = cost
            costByTask[assignments[i].taskId, default: 0] += cost
        }
        if assignments != self.assignments { self.assignments = assignments }
        changeTasks { tasks in
            for i in tasks.indices {
                tasks[i].calculatedCost = tasks[i].taskType == .summary ? 0 : costByTask[tasks[i].id] ?? 0
            }
        }
    }

    public func assignResource(resourceId: String, to taskId: String, units: Double = 1.0) {
        guard tasks.contains(where: { $0.id == taskId }),
              let res = resources.first(where: { $0.id == resourceId }),
              !assignments.contains(where: { $0.taskId == taskId && $0.resourceId == resourceId }) else { return }
        // Work and cost are filled in by recomputeTaskCosts().
        let asg = ResourceAssignment(taskId: taskId, resourceId: resourceId, units: units)
        recordUndo(L("Kaynak Ata"))
        assignments.append(asg)
        Task { await rescheduleAndPersist() }
        showToast(L("\(res.name) atandı."))
    }

    public func removeAssignment(id: String) {
        guard assignments.contains(where: { $0.id == id }) else { return }
        recordUndo(L("Atamayı Kaldır"))
        assignments.removeAll { $0.id == id }
        Task { await rescheduleAndPersist() }
    }

    // MARK: File I/O (MSPDI XML, MPP Sidecar, CSV)

    public func exportMSPDIXMLDialog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name).xml"
        if panel.runModal() == .OK, let url = panel.url {
            let xml = MSPDIXMLExporter.exportXML(
                project: project,
                tasks: tasks,
                dependencies: dependencies,
                resources: resources,
                assignments: assignments,
                calendar: activeCalendar,
                calendarExceptions: calendarExceptions,
                resourceLeaves: leavesByResource
            )
            do {
                try Data(xml.utf8).write(to: url, options: .atomic)
                showToast(L("MS Project XML dışa aktarıldı."))
            } catch {
                showToast(L("XML yazma hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    public func importMSPDIXMLDialog() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.xml]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        showToast(L("Dosya okunuyor…"))
        Task {
            do {
                let bundle = try await Self.readXML(url)
                guard applyImportedBundle(bundle) else { return }
                showToast(L("XML içe aktarıldı (\(bundle.tasks.count) görev).\(calendarNote(bundle))"))
            } catch {
                showToast(L("XML içe aktarma hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    // Large files take a while, so they are read off the main thread.
    private nonisolated static func readXML(_ url: URL) async throws -> ImportedProjectBundle {
        try MSPDIXMLImporter.importXML(data: ImportFile.read(url, limit: ImportLimits.maxTextFile))
    }

    /// Nil when the character encoding is not known
    private nonisolated static func readCSV(_ url: URL, into project: Project) async throws
        -> (tasks: [TaskItem], dependencies: [TaskDependency], problems: [String])? {
        guard let raw = SpreadsheetIO.decode(try ImportFile.read(url, limit: ImportLimits.maxTextFile)) else { return nil }
        return SpreadsheetIO.importTasks(
            fromCSV: raw,
            projectId: project.id,
            projectStart: project.startDate,
            hoursPerDay: project.hoursPerDay,
            hasHeader: true,
            mapping: SpreadsheetIO.detectMapping(inCSV: raw)
                ?? SpreadsheetColumnMapping(nameColumn: 0, durationColumn: 1, wbsColumn: nil, predecessorsColumn: 2)
        )
    }

    public func importMPPDialog() {
        let panel = NSOpenPanel()
        if panel.runModal() == .OK, let url = panel.url {
            Task {
                do {
                    // The conversion can take a while; keep it off the main thread.
                    let bundle = try await Task.detached { try MPXJSidecarBridge().importMPP(fileURL: url) }.value
                    guard applyImportedBundle(bundle) else { return }
                    showToast(L(".mpp içe aktarıldı (\(bundle.tasks.count) görev).\(calendarNote(bundle))"))
                } catch {
                    showToast(UserMessage.text(for: error))
                }
            }
        }
    }

    public func exportCSVDialog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name).csv"
        if panel.runModal() == .OK, let url = panel.url {
            let data = SpreadsheetIO.exportCSV(project: project, tasks: tasks, dependencies: dependencies, formats: formats)
            do {
                try data.write(to: url, options: .atomic)
                showToast(L("CSV dışa aktarıldı."))
            } catch {
                showToast(L("CSV hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    public func exportPDFDialog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name).pdf"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try planPDF().write(to: url, options: .atomic)
                showToast(L("Çok sayfalı vektör PDF dışa aktarıldı."))
            } catch {
                showToast(L("PDF hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    private func planPDF() throws -> Data {
        try PDFExportEngine.exportPDF(
            project: project,
            tasks: filteredTasks,
            options: PDFExportOptions(paperSize: .a4, landscape: true, highlightCritical: highlightCriticalPath),
            letterhead: letterhead(),
            formats: formats
        )
    }

    /// Prints the same pages as the PDF.
    func printPlan() {
        do {
            let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
            info.orientation = .landscape
            guard let pages = PDFDocument(data: try planPDF()),
                  let operation = pages.printOperation(for: info, scalingMode: .pageScaleToFit, autoRotate: true) else {
                throw UserError(L("Sayfa çizilemedi."), detail: "print operation")
            }
            operation.jobTitle = project.name
            operation.run()
        } catch {
            showToast(L("Yazdırılamadı: \(UserMessage.text(for: error))"))
        }
    }

    public func exportExcelDialog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name).xlsx"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = ExcelExport.workbook(
                    project: project, tasks: tasks, dependencies: dependencies, letterhead: letterhead(), formats: formats
                )
                try data.write(to: url, options: .atomic)
                showToast(L("Excel dosyası dışa aktarıldı."))
            } catch {
                showToast(L("Excel dosyası yazılamadı: \(UserMessage.text(for: error))"))
            }
        }
    }

    public func exportPNGDialog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name).png"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try PDFExportEngine.exportPNG(
                    project: project,
                    tasks: filteredTasks,
                    highlightCritical: highlightCriticalPath,
                    letterhead: letterhead(),
                    formats: formats
                )
                try data.write(to: url, options: .atomic)
                showToast(L("Yüksek çözünürlüklü PNG dışa aktarıldı."))
            } catch {
                showToast(L("PNG hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    /// Gives a project from before logos were part of the file the one that was kept on this Mac. It is written with
    /// the next change, so that looking at a file does not change it.
    func adoptCompanyLogo() {
        guard isFullyLoaded, !logos.isCompanyDecided, let logo = companyStore.load().logo else { return }
        logos.company = logo
        logos.isCompanyDecided = true
    }

    private func letterhead() -> Letterhead {
        adoptCompanyLogo()
        return Letterhead(
            companyName: companyStore.load().name, customerName: project.customerName ?? "", logo: logos.company, customerLogo: logos.customer
        )
    }

    /// Returns false when the logo for new projects could not be stored; then nothing changes.
    func updateCustomerInfo(
        companyName: String, customerName: String, companyLogo: Data?, customerLogo: Data?, isLogoForNewProjects: Bool
    ) -> Bool {
        let stored = companyStore.load()
        var company = stored
        company.name = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
        if isLogoForNewProjects { company.logo = companyLogo }
        if company != stored {
            do { try companyStore.save(company) } catch { return false }
        }
        let trimmed = customerName.trimmingCharacters(in: .whitespacesAndNewlines)
        let customer = trimmed.isEmpty ? nil : trimmed
        let newLogos = ProjectLogos(
            company: companyLogo, customer: customerLogo, isCompanyDecided: logos.isCompanyDecided || companyLogo != logos.company
        )
        guard customer != project.customerName || newLogos != logos else { return true }
        recordUndo(L("Firma ve Müşteri Bilgileri"))
        project.customerName = customer
        logos = newLogos
        Task { await rescheduleAndPersist() }
        return true
    }

    /// Saves the whole plan without costs and other internal details.
    public func exportForCustomerDialog(_ format: CustomerExport.Format) {
        saveForCustomer(L("Müşteri"), format) { letterhead in
            try CustomerExport.data(
                format, project: project, tasks: tasks, dependencies: dependencies,
                calendar: activeCalendar, calendarExceptions: calendarExceptions, letterhead: letterhead, formats: formats
            )
        }
    }

    /// Saves the dashboard without costs and other internal details, as PDF or PNG.
    func exportDashboardForCustomerDialog(_ format: CustomerExport.Format) {
        saveForCustomer(L("Durum Özeti"), format) { letterhead in
            guard let summary = dashboardSummary(now: DashboardSummary.currentTime()) else { throw CustomerDashboardPage.ExportError.failed }
            return try CustomerDashboardPage(vm: self, summary: summary, letterhead: letterhead).data(format)
        }
    }

    private func saveForCustomer(_ kind: String, _ format: CustomerExport.Format, _ makeData: (Letterhead) throws -> Data) {
        guard !tasks.isEmpty else {
            showToast(L("Müşteri çıktısı için önce görev ekleyin."))
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(project.name) - \(kind).\(format.rawValue)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try makeData(letterhead())
            try data.write(to: url, options: .atomic)
            showToast(L("Müşteri çıktısı hazır: maliyet, kaynak ve not içermez."))
        } catch {
            showToast(L("Müşteri çıktısı yazılamadı: \(UserMessage.text(for: error))"))
        }
    }

    public func importCSVDialog() {
        let panel = NSOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        showToast(L("Dosya okunuyor…"))
        Task {
            do {
                guard let imported = try await Self.readCSV(url, into: project) else {
                    showToast(L("CSV okunamadı: dosyanın karakter kodlaması tanınmıyor."))
                    return
                }
                guard !imported.tasks.isEmpty else {
                    showToast(L("Dosyada görev bulunamadı; proje değiştirilmedi."))
                    return
                }
                recordUndo(L("CSV İçe Aktar"))
                // The file has only the day of a manually scheduled task
                let calendar = activeCalendarCalculator
                tasks += imported.tasks.map { task in
                    guard task.schedulingMode == .manual else { return task }
                    var task = task
                    task.startDate = calendar.nextWorkingStart(from: task.startDate)
                    return task
                }
                dependencies.append(contentsOf: imported.dependencies)
                Task { await rescheduleAndPersist() }
                var text = L("\(imported.tasks.count) görev CSV'den aktarıldı.")
                if !imported.problems.isEmpty {
                    let more = imported.problems.count > 3 ? L("\n… ve \(imported.problems.count - 3) sorun daha") : ""
                    text += L(" \(imported.problems.count) hücre kullanılamadı:\n\(imported.problems.prefix(3).joined(separator: "\n"))\(more)")
                }
                showToast(text)
            } catch {
                showToast(L("CSV okuma hatası: \(UserMessage.text(for: error))"))
            }
        }
    }

    private func calendarNote(_ bundle: ImportedProjectBundle) -> String {
        var note = ""
        if let skipped = bundle.calendar?.skippedCount, skipped > 0 {
            note += L(" Takvimdeki \(skipped) yinelenen ya da dönemsel kayıt desteklenmediği için alınmadı.")
        }
        if bundle.skippedLeaveCount > 0 {
            note += L(" Kaynak takvimlerindeki \(bundle.skippedLeaveCount) özel çalışma saati ya da yinelenen kayıt desteklenmediği için alınmadı.")
        }
        return note
    }

    /// Replaces the project. Returns false, and changes nothing, when the file has no tasks.
    private func applyImportedBundle(_ bundle: ImportedProjectBundle) -> Bool {
        guard !bundle.tasks.isEmpty else {
            showToast(L("Dosyada görev yok; proje değiştirilmedi."))
            return false
        }
        recordUndo(L("Proje İçe Aktar"))
        let pid = project.id
        var remappedTasks = bundle.tasks
        for i in remappedTasks.indices { remappedTasks[i].projectId = pid }
        var remappedDeps = bundle.dependencies
        for i in remappedDeps.indices { remappedDeps[i].projectId = pid }
        var remappedRes = bundle.resources
        for i in remappedRes.indices { remappedRes[i].projectId = pid }

        tasks = remappedTasks
        dependencies = remappedDeps
        resources = remappedRes
        assignments = bundle.assignments
        // It belongs to the tasks that were just replaced
        baseline = nil
        baselineTasks = []
        removeUnusedResourceCalendars()
        project.name = bundle.project.name
        project.startDate = bundle.project.startDate
        project.currencyCode = bundle.project.currencyCode
        project.hoursPerDay = bundle.project.hoursPerDay
        // A file without a calendar keeps the one of this project
        if let imported = bundle.calendar, let index = calendars.firstIndex(where: { $0.id == activeCalendar?.id }) {
            project.hoursPerWeek = bundle.project.hoursPerWeek
            calendars[index].workingWeek = imported.week
            if !imported.name.isEmpty { calendars[index].name = imported.name }
            let calendarId = calendars[index].id
            calendarExceptions = imported.exceptions
                .map { var ex = $0; ex.calendarId = calendarId; return ex }
                .sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        }
        for index in resources.indices {
            guard let leaves = bundle.resourceLeaves[resources[index].id] else { continue }
            setLeaves(leaves.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }, at: index)
        }
        selectedTaskId = tasks.first?.id

        Task { await rescheduleAndPersist() }
        return true
    }

    // MARK: Task Mutations

    /// Fills an empty project with example content. Resources and holidays the user already added stay.
    public func loadSampleProject() {
        guard tasks.isEmpty else { return }
        recordUndo(L("Örnek Projeyi Yükle"))
        if calendarExceptions.isEmpty, let holidays = try? missingHolidays(in: "TR") {
            calendarExceptions = holidays.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        }
        let sample = SampleProject(projectId: project.id, startDate: project.startDate, calendar: activeCalendarCalculator)
        tasks = sample.tasks
        dependencies = sample.dependencies
        resources += sample.resources
        assignments = sample.assignments
        if ProjectTemplateFactory.isDefaultName(project.name) { project.name = SampleProject.name }
        selectedTaskId = tasks.first?.id
        Task { await rescheduleAndPersist() }
        showToast(L("Örnek proje yüklendi. Kaldırmak için ⌘Z."))
    }

    public func addTask(type: TaskType = .task) {
        recordUndo(L("Görev Ekle"))
        let insertIndex: Int
        let outline: Int
        let parentId: String?

        if let selId = selectedTaskId, let idx = tasks.firstIndex(where: { $0.id == selId }) {
            insertIndex = idx + 1
            if tasks[idx].isCollapsed { tasks[idx].isCollapsed = false }
            outline = tasks[idx].taskType == .summary ? tasks[idx].outlineLevel + 1 : tasks[idx].outlineLevel
            parentId = tasks[idx].taskType == .summary ? tasks[idx].id : tasks[idx].parentId
        } else {
            insertIndex = tasks.count
            outline = 0
            parentId = nil
        }

        let title: String
        let dur: Int
        switch type {
        case .task: title = L("Yeni Görev \(tasks.count + 1)"); dur = project.minutesPerDay
        case .milestone: title = L("Kilometre Taşı"); dur = 0
        case .summary: title = L("Yeni Özet Görev"); dur = project.minutesPerDay
        }

        let newTask = TaskItem(
            projectId: project.id,
            parentId: parentId,
            outlineLevel: outline,
            sortOrder: insertIndex,
            name: title,
            taskType: type,
            durationMinutes: dur,
            startDate: project.startDate,
            endDate: project.startDate
        )
        tasks.insert(newTask, at: insertIndex)
        showAdded([newTask.id])
        selectedTaskId = newTask.id
        Task { await rescheduleAndPersist() }
    }

    /// New tasks must not stay invisible because of a filter.
    func showAdded(_ ids: [String]) {
        guard filterMode != .all, !Set(ids).isSubset(of: filteredTasks.map(\.id)) else { return }
        filterMode = .all
        showToast(L("Eklenen görev süzgece uymadığı için süzgeç kapatıldı."))
    }

    public func deleteSelectedTask() { deleteSelectedTask(undoLabel: L("Görev Sil")) }

    /// Deleting a summary task deletes everything below it, as the database schema does.
    func deleteSelectedTask(undoLabel: String) {
        let roots = selectedRootIndices
        guard let first = roots.first else { return }
        recordUndo(undoLabel)
        let formerParents = Set(tasks.compactMap(\.parentId))
        let removed = Set(roots.flatMap { tasks[subtreeRange(at: $0)].map(\.id) })
        tasks.removeAll { removed.contains($0.id) }
        dependencies.removeAll { removed.contains($0.predecessorId) || removed.contains($0.successorId) }
        assignments.removeAll { removed.contains($0.taskId) }
        rebuildHierarchy(formerParents: formerParents)
        selectedTaskId = first < tasks.count ? tasks[first].id : Self.withoutCollapsedRows(tasks).last?.id
        Task { await rescheduleAndPersist() }
    }

    public func indentSelectedTask() {
        var levels = tasks.map(\.outlineLevel)
        for idx in selectedRootIndices where idx > 0 && levels[idx] <= levels[idx - 1] {
            for i in subtreeRange(at: idx) { levels[i] += 1 }
        }
        applyLevels(levels, undoLabel: L("Girintile"))
    }

    public func outdentSelectedTask() {
        var levels = tasks.map(\.outlineLevel)
        for idx in selectedRootIndices where levels[idx] > 0 {
            for i in subtreeRange(at: idx) { levels[i] -= 1 }
        }
        applyLevels(levels, undoLabel: L("Çıkıntıla"))
    }

    private func applyLevels(_ levels: [Int], undoLabel: String) {
        guard levels != tasks.map(\.outlineLevel) else { return }
        recordUndo(undoLabel)
        changeTasks { tasks in for i in tasks.indices { tasks[i].outlineLevel = levels[i] } }
        rebuildHierarchy()
        for id in selectedTaskIds { reveal(id) }
        Task { await rescheduleAndPersist() }
    }

    /// Derives parents and summary types from the order and levels of the rows.
    /// `formerParents` are needed when subtasks have already been removed.
    func rebuildHierarchy(formerParents: Set<String>? = nil) {
        var tasks = tasks
        let oldParents = formerParents ?? Set(tasks.compactMap(\.parentId))
        var path: [(level: Int, id: String)] = []
        for i in tasks.indices {
            while let last = path.last, last.level >= tasks[i].outlineLevel { path.removeLast() }
            tasks[i].parentId = path.last?.id
            path.append((tasks[i].outlineLevel, tasks[i].id))
        }
        let newParents = Set(tasks.compactMap(\.parentId))
        for i in tasks.indices {
            if newParents.contains(tasks[i].id) {
                if tasks[i].taskType != .summary { ownValues[tasks[i].id] = (tasks[i].durationMinutes, tasks[i].percentComplete) }
                tasks[i].taskType = .summary
            } else if oldParents.contains(tasks[i].id) {
                // A former summary that lost its last child becomes a normal task again
                if let own = ownValues.removeValue(forKey: tasks[i].id) {
                    tasks[i].durationMinutes = own.duration
                    tasks[i].percentComplete = own.percent
                }
                tasks[i].taskType = tasks[i].durationMinutes == 0 ? .milestone : .task
                tasks[i].isCollapsed = false
            }
        }
        if tasks != self.tasks { self.tasks = tasks }
    }

    public func updateTaskName(id: String, name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let idx = tasks.firstIndex(where: { $0.id == id }), tasks[idx].name != name else { return }
        guard !name.isEmpty else {
            showToast(L("Görev adı boş olamaz."))
            return
        }
        recordUndo(L("Ad Değiştir"))
        tasks[idx].name = name
        Task { await rescheduleAndPersist() }
    }

    public func updateTaskDuration(id: String, text: String) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        guard let mins = DurationAndPredecessorParser.parseDurationMinutes(text, hoursPerDay: project.hoursPerDay), mins >= 0 else {
            showToast(L("Süre anlaşılamadı ya da çok uzun: \(text.prefix(40)). Örnek: 5g, 4s, 2hf, 30dk"))
            return
        }
        guard tasks[idx].durationMinutes != mins else { return }
        recordUndo(L("Süre Değiştir"))
        tasks[idx].durationMinutes = mins
        if mins == 0 && tasks[idx].taskType != .summary {
            tasks[idx].taskType = .milestone
        } else if mins > 0 && tasks[idx].taskType == .milestone {
            tasks[idx].taskType = .task
        }
        Task { await rescheduleAndPersist() }
    }

    public func updateTaskDurationMinutes(id: String, minutes: Int) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }), tasks[idx].durationMinutes != max(0, minutes) else { return }
        recordUndo(L("Süre Güncelle"))
        tasks[idx].durationMinutes = max(0, minutes)
        Task { await rescheduleAndPersist() }
    }

    public func moveTaskStartDate(id: String, newStartEpoch: Int64) {
        guard let task = tasks.first(where: { $0.id == id }), task.taskType != .summary else { return }
        let calendar = activeCalendarCalculator
        let isMoment = task.taskType == .milestone || task.durationMinutes == 0
        let wanted = isMoment ? calendar.milestoneTime(from: newStartEpoch) : calendar.nextWorkingStart(from: newStartEpoch)
        guard let result = setStart(of: id, to: wanted, undoLabel: L("Tarih Taşı")) else {
            showToast(L("\(task.name) o güne taşınamıyor: gün tatil ya da öncüller, kısıt veya proje başlangıcı izin vermiyor."))
            return
        }
        let notes = [
            result.start == wanted ? nil : L("Başlangıç \(formats.date(result.start)) oldu: öncüller veya proje başlangıcı izin vermiyor."),
            result.replaced.map { L("Önceki kısıt (\($0.title)) kaldırıldı.") }
        ].compactMap { $0 }
        if !notes.isEmpty { showToast(notes.joined(separator: " ")) }
    }

    /// Plans a task for a date. Returns where it really starts and the constraint this replaced, or nil when
    /// the task would stay where it is; then nothing changes.
    func setStart(of id: String, to start: Int64, undoLabel: String) -> (start: Int64, replaced: ConstraintType?)? {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return nil }
        let old = tasks[idx]
        var new = old
        if old.schedulingMode == .manual {
            new.startDate = start
        } else {
            if old.constraintType != .MSO { new.constraintType = .SNET }
            new.constraintDate = start
        }
        var trial = tasks
        trial[idx] = new
        let result = SchedulingEngine.compute(
            project: project, tasks: trial, dependencies: dependencies, calendar: activeCalendarCalculator
        ).tasks[idx].startDate
        guard result != old.startDate else { return nil }
        recordUndo(undoLabel)
        tasks[idx] = new
        Task { await rescheduleAndPersist() }
        return (result, new.constraintType != old.constraintType && old.constraintType != .ASAP ? old.constraintType : nil)
    }

    /// Percentage as typed in the table.
    public func updatePercent(id: String, text: String) {
        guard let value = formats.parseNumber(text), (0...100).contains(value) else {
            showToast(L("Yüzde anlaşılamadı: \(text.prefix(40)). 0 ile 100 arasında bir sayı yazın."))
            return
        }
        setPercentComplete(id: id, percent: value)
    }

    public func updateFixedCost(id: String, text: String) {
        guard let value = formats.parseNumber(text), value >= 0, value <= 1e12 else {
            showToast(L("Tutar anlaşılamadı: \(text.prefix(40)). Örnek: 1.500,50"))
            return
        }
        updateTaskField(id: id) { $0.fixedCost = value }
    }

    public func setPercentComplete(id: String, percent: Double) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }), tasks[idx].taskType != .summary,
              tasks[idx].percentComplete != min(100, max(0, percent)) else { return }
        recordUndo(L("İlerleme Güncelle"))
        tasks[idx].percentComplete = min(100, max(0, percent))
        Task { await rescheduleAndPersist() }
    }

    public func setPercentOfSelection(_ percent: Double) {
        let affected = tasks.indices.filter {
            selectedTaskIds.contains(tasks[$0].id) && tasks[$0].taskType != .summary && tasks[$0].percentComplete != percent
        }
        guard !affected.isEmpty else { return }
        recordUndo(L("İlerleme Güncelle"))
        changeTasks { tasks in for i in affected { tasks[i].percentComplete = percent } }
        Task { await rescheduleAndPersist() }
    }

    /// Gives all selected tasks the mode the inspected task does not have now.
    public func toggleSchedulingModeOfSelection() {
        guard let current = selectedTask?.schedulingMode else { return }
        recordUndo(L("Planlama Modu"))
        let selected = selectedTaskIds
        changeTasks { tasks in
            for i in tasks.indices where selected.contains(tasks[i].id) {
                tasks[i].schedulingMode = current == .auto ? .manual : .auto
            }
        }
        Task { await rescheduleAndPersist() }
    }

    public func toggleSchedulingMode(id: String) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        recordUndo(L("Planlama Modu"))
        tasks[idx].schedulingMode = tasks[idx].schedulingMode == .auto ? .manual : .auto
        Task { await rescheduleAndPersist() }
    }

    public func updateTaskField(id: String, mutate: (inout TaskItem) -> Void) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        var changed = tasks[idx]
        mutate(&changed)
        guard changed != tasks[idx] else { return }
        recordUndo(L("Görev Güncelle"))
        tasks[idx] = changed
        Task { await rescheduleAndPersist() }
    }

    public func updatePredecessors(for taskId: String, text: String) {
        guard tasks.contains(where: { $0.id == taskId }) else { return }
        guard let parsed = DurationAndPredecessorParser.parsePredecessorsStrictly(text, hoursPerDay: project.hoursPerDay) else {
            showToast(L("Öncül anlaşılamadı: \(text). Örnek: 2, 3SS+2g"))
            return
        }
        if let invalid = parsed.first(where: { $0.rowNumber > tasks.count || tasks[$0.rowNumber - 1].id == taskId }) {
            showToast(L("Öncül olarak kullanılamaz: \(invalid.rowNumber). satır"))
            return
        }
        let rows = rowNumberMap()
        let current = dependencies.filter { $0.successorId == taskId }.compactMap { dep in
            rows[dep.predecessorId].map { ParsedPredecessor(rowNumber: $0, type: dep.type, lagMinutes: dep.lagMinutes) }
        }
        guard parsed != current else { return }
        recordUndo(L("Öncül Güncelle"))

        // Remove old incoming deps for taskId
        dependencies.removeAll { $0.successorId == taskId }

        for item in parsed {
            let pIdx = item.rowNumber - 1
            guard pIdx >= 0 && pIdx < tasks.count else { continue }
            let predId = tasks[pIdx].id
            guard predId != taskId,
                  !dependencies.contains(where: { $0.predecessorId == predId && $0.successorId == taskId }) else { continue }
            let dep = TaskDependency(
                projectId: project.id,
                predecessorId: predId,
                successorId: taskId,
                type: item.type,
                lagMinutes: item.lagMinutes
            )
            dependencies.append(dep)
        }
        Task { await rescheduleAndPersist() }
    }

    /// Links the task to the row above it, or several selected tasks to each other in row order.
    public func linkWithPreviousTask() {
        // The rows on screen, not ones hidden by a filter or a collapsed summary
        let rows = visibleTasks
        var chain: [TaskItem]
        if selectedTaskIds.count > 1 {
            chain = rows.filter { selectedTaskIds.contains($0.id) && $0.taskType != .summary }
        } else {
            guard let row = rows.firstIndex(where: { $0.id == selectedTaskId }), row > 0 else { return }
            chain = [rows[row - 1], rows[row]]
            guard chain.allSatisfy({ $0.taskType != .summary }) else { return }
        }
        let missing = zip(chain, chain.dropFirst()).filter { pred, succ in
            !dependencies.contains { $0.predecessorId == pred.id && $0.successorId == succ.id }
        }
        guard !missing.isEmpty else { return }
        recordUndo(L("Görev Bağla"))
        dependencies += missing.map {
            TaskDependency(projectId: project.id, predecessorId: $0.id, successorId: $1.id, type: .FS, lagMinutes: 0)
        }
        Task { await rescheduleAndPersist() }
    }

    public func unlinkSelectedTask() {
        guard dependencies.contains(where: { selectedTaskIds.contains($0.successorId) }) else { return }
        recordUndo(L("Bağı Kaldır"))
        dependencies.removeAll { selectedTaskIds.contains($0.successorId) }
        Task { await rescheduleAndPersist() }
    }

    public func applyResolution(_ resolution: ViolationResolution) {
        recordUndo(L("Çakışma Çöz"))
        if resolution.actionType == "remove_dependency" {
            dependencies.removeAll { $0.id == resolution.targetId }
            showToast(L("Döngüsel bağımlılık kaldırıldı."))
        } else if resolution.actionType == "relax_constraint",
                  let idx = tasks.firstIndex(where: { $0.id == resolution.targetId }) {
            tasks[idx].constraintType = .ASAP
            tasks[idx].constraintDate = nil
            showToast(L("Kısıt kaldırıldı."))
        } else if resolution.actionType == "schedule_automatically",
                  let idx = tasks.firstIndex(where: { $0.id == resolution.targetId }) {
            tasks[idx].schedulingMode = .auto
            showToast(L("Görev artık otomatik planlanıyor."))
        }
        Task { await rescheduleAndPersist() }
    }

    // MARK: Baseline

    public func captureBaseline0() {
        let isReplacing = baseline != nil
        recordUndo(L("Baseline Kaydet"))
        let new = Baseline(projectId: project.id, name: L("Ana Baseline"))
        baseline = new
        baselineTasks = tasks.map {
            BaselineTask(
                baselineId: new.id, taskId: $0.id, startDate: $0.startDate, endDate: $0.endDate, durationMinutes: $0.durationMinutes,
                cost: $0.calculatedCost + $0.fixedCost, workMinutes: $0.durationMinutes
            )
        }
        baselineChanged()
        showToast(isReplacing ? L("Yeni baseline öncekinin yerine kaydedildi. Geri almak için ⌘Z.") : L("Ana Baseline (Slot 0) kaydedildi."))
    }

    public func clearBaseline0() {
        guard baseline != nil else {
            showToast(L("Kaydedilmiş baseline yok."))
            return
        }
        recordUndo(L("Baseline Temizle"))
        baseline = nil
        baselineTasks = []
        baselineChanged()
        showToast(L("Baseline temizlendi. Geri almak için ⌘Z."))
    }

    private func baselineChanged() {
        variances = BaselineEngine.computeVariances(tasks: tasks, baselineTasks: baselineTasks, calendar: activeCalendarCalculator)
        do {
            try persist()
        } catch {
            showToast(L("Değişiklikler kaydedilemedi: \(UserMessage.text(for: error))"))
        }
        notifyUserChangeIfNeeded()
    }
}
