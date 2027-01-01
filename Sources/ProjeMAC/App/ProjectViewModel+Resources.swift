import Foundation
import ProjeMACCore

extension ProjectViewModel {
    private static func initials(of name: String) -> String? {
        let letters = name.split(separator: " ").compactMap(\.first).map(String.init).joined().uppercased()
        return letters.isEmpty ? nil : String(letters.prefix(3))
    }

    public func addResource(name: String, type: ResourceType, standardRate: Double, costPerUse: Double, maxUnits: Double) {
        let isDuplicate = resources.contains { SearchText.normalize($0.name) == SearchText.normalize(name) }
        recordUndo(L("Kaynak Ekle"))
        resources.append(ResourceItem(
            projectId: project.id,
            name: name,
            initials: Self.initials(of: name),
            resourceType: type,
            maxUnits: maxUnits,
            standardRate: standardRate,
            costPerUse: costPerUse
        ))
        Task { await rescheduleAndPersist() }
        showToast(isDuplicate ? L("\(name) eklendi, ancak aynı adda bir kaynak zaten vardı. Geri almak için ⌘Z.") : L("Kaynak eklendi: \(name)"))
    }

    public func updateResource(id: String, mutate: (inout ResourceItem) -> Void) {
        guard let idx = resources.firstIndex(where: { $0.id == id }) else { return }
        let old = resources[idx]
        var new = old
        mutate(&new)
        new.name = new.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard new != old, !new.name.isEmpty, new.standardRate >= 0, new.costPerUse >= 0, new.maxUnits > 0 else { return }
        // Initials the user or a file chose stay
        if new.name != old.name, old.initials == Self.initials(of: old.name) { new.initials = Self.initials(of: new.name) }
        recordUndo(L("Kaynak Düzenle"))
        resources[idx] = new
        Task { await rescheduleAndPersist() }
    }

    public func deleteResource(id: String) {
        guard let resource = resources.first(where: { $0.id == id }) else { return }
        let count = assignments.filter { $0.resourceId == id }.count
        recordUndo(L("Kaynak Sil"))
        resources.removeAll { $0.id == id }
        assignments.removeAll { $0.resourceId == id }
        removeUnusedResourceCalendars()
        Task { await rescheduleAndPersist() }
        showToast(L("\(resource.name) silindi\(count > 0 ? L(", \(count) atama kaldırıldı") : ""). Geri almak için ⌘Z."))
    }

    /// `units` is the share of working time (1 = 100 %) or, for material and cost, the quantity.
    public func setAssignmentUnits(id: String, units: Double) {
        guard let idx = assignments.firstIndex(where: { $0.id == id }), units > 0, units != assignments[idx].units else { return }
        recordUndo(L("Atama Miktarı"))
        assignments[idx].units = units
        Task { await rescheduleAndPersist() }
    }

    // MARK: Leave

    public func leaves(of resourceId: String) -> [CalendarException] {
        guard let calendarId = resources.first(where: { $0.id == resourceId })?.calendarId else { return [] }
        return resourceLeaves.filter { $0.calendarId == calendarId }
    }

    var leavesByResource: [String: [CalendarException]] {
        let byCalendar = Dictionary(grouping: resourceLeaves, by: \.calendarId)
        return Dictionary(
            resources.compactMap { r in r.calendarId.flatMap { byCalendar[$0] }.map { (r.id, $0) } }, uniquingKeysWith: { first, _ in first }
        )
    }

    /// Replaces all days off of a resource in one undo step. They are kept in a calendar of its own.
    public func updateLeaves(of resourceId: String, _ leaves: [CalendarException]) {
        guard let idx = resources.firstIndex(where: { $0.id == resourceId }) else { return }
        let sorted = leaves.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        let current = self.leaves(of: resourceId).sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        guard sorted != current else { return }
        recordUndo(L("İzinler"))
        setLeaves(sorted, at: idx)
        Task { await rescheduleAndPersist() }
    }

    func setLeaves(_ leaves: [CalendarException], at idx: Int) {
        let resourceId = resources[idx].id
        let calendarId: String
        // Two resources could share a calendar in a file from elsewhere; the change is meant for one
        if let own = resources[idx].calendarId, own != activeCalendar?.id, calendars.contains(where: { $0.id == own }),
           !resources.contains(where: { $0.id != resourceId && $0.calendarId == own }) {
            calendarId = own
        } else {
            let calendar = WorkCalendar(
                projectId: project.id, name: resources[idx].name, isBaseCalendar: false, baseCalendarId: activeCalendar?.id,
                workingWeek: activeCalendar?.workingWeek ?? .standard
            )
            calendars.append(calendar)
            calendarId = calendar.id
        }
        let isShared = calendarId != resources[idx].calendarId
        resources[idx].calendarId = calendarId
        resourceLeaves.removeAll { $0.calendarId == calendarId }
        resourceLeaves += leaves.map {
            var leave = $0
            if isShared { leave.id = UUID().uuidString }
            leave.calendarId = calendarId
            return leave
        }
    }

    /// Calendars of resources that no longer exist, with their days off.
    func removeUnusedResourceCalendars() {
        let used = Set(resources.compactMap(\.calendarId) + tasks.compactMap(\.calendarId))
        let unused = Set(calendars.filter { !$0.isBaseCalendar && $0.id != activeCalendar?.id && !used.contains($0.id) }.map(\.id))
        guard !unused.isEmpty else { return }
        calendars.removeAll { unused.contains($0.id) }
        resourceLeaves.removeAll { unused.contains($0.calendarId) }
    }

    func describe(_ overload: ResourceOverload) -> String {
        let first = formats.date(overload.start)
        let last = formats.date(overload.end - 1) // a leave ends at midnight
        let names = overload.taskIds.compactMap { id in tasks.first { $0.id == id }?.name }
        let more = names.count > 3 ? L(" ve \(names.count - 3) görev daha") : ""
        let load = overload.isLeave ? L("izinli") : L("\(formats.percent(overload.peakUnits * 100)) yük")
        return "\(first == last ? first : "\(first) – \(last)"): \(load) (\(names.prefix(3).joined(separator: ", "))\(more))"
    }

    /// Shows the tasks of an overload in the Gantt view.
    func showTasks(of overload: ResourceOverload) {
        activeView = .gantt
        filterMode = .all
        for id in overload.taskIds { reveal(id) }
        select(Set(overload.taskIds), primary: overload.taskIds.first)
    }

    // MARK: Leveling

    /// Delays tasks until no resource is overloaded any more, in one undo step.
    public func levelResources() async {
        guard !isLeveling else { return }
        guard !overloads.isEmpty else {
            showToast(L("Aşırı yük ya da izin çakışması yok."))
            return
        }
        isLeveling = true
        defer { isLeveling = false }
        await rescheduleAndPersist()
        let input = (project, tasks, dependencies, resources, assignments, calendarExceptions + resourceLeaves, calendars)
        let result = await ResourceLevelingEngine.level(
            project: project, tasks: tasks, dependencies: dependencies, resources: resources,
            assignments: assignments, calendar: activeCalendarCalculator, leaves: leavesByResource
        )
        guard input.0 == project, input.1 == tasks, input.2 == dependencies, input.3 == resources,
              input.4 == assignments, input.5 == calendarExceptions + resourceLeaves, input.6 == calendars else {
            showToast(L("Dengeleme sırasında proje değişti; komutu yeniden çalıştırın."))
            return
        }
        guard result.isComplete else {
            showToast(L("Dengeli bir çizelge bulunamadı; hiçbir görev değiştirilmedi."))
            return
        }
        guard !result.delays.isEmpty else {
            showToast(L("Çakışan görevler kaydırılamıyor: başlamış, elle planlanmış, sabit tarihli ya da tek başına kapasiteyi aşıyor."))
            return
        }

        let oldFinish = project.finishDate
        let oldConflicts = violations.count
        recordUndo(L("Kaynakları Dengele"))
        changeTasks { tasks in
            for i in tasks.indices {
                guard let start = result.delays[tasks[i].id] else { continue }
                tasks[i].constraintType = .SNET
                tasks[i].constraintDate = start
            }
        }
        select(Set(result.delays.keys), primary: tasks.first { result.delays[$0.id] != nil }?.id)
        for id in result.delays.keys { reveal(id) }
        await rescheduleAndPersist()

        var text = L("\(result.delays.count) görev kaydırıldı.")
        if let old = oldFinish, let new = project.finishDate {
            text += DateText.isSameDay(old, new) ? L(" Proje bitişi aynı kaldı.") : L(" Proje bitişi \(formats.date(old)) → \(formats.date(new)).")
        }
        if !overloads.isEmpty { text += L(" \(overloads.count) çakışma kaldı; görevleri kaydırılamıyor.") }
        if violations.count > oldConflicts { text += L(" Yeni tarih çakışmaları var.") }
        showToast(text + L(" Geri almak için ⌘Z."))
    }
}
