import AppKit
import ProjeMACCore

/// What copied tasks look like on the clipboard; also works between two open projects.
private struct TaskClip: Codable {
    var isCut: Bool
    /// Root tasks come with everything below them, in row order.
    var tasks: [TaskItem]
    var rootIds: [String]
    /// Every link that touches one of the tasks
    var dependencies: [TaskDependency]
    var assignments: [ResourceAssignment]
    var resources: [ResourceItem]
}

extension ProjectViewModel {
    static let clipType = NSPasteboard.PasteboardType("com.projemac.tasks")

    public var canPasteTasks: Bool { pasteboard.availableType(from: [Self.clipType]) != nil }

    public func copySelectedTasks() { writeClip(isCut: false) }

    public func cutSelectedTasks() {
        guard writeClip(isCut: true) else { return }
        deleteSelectedTask(undoLabel: L("Kes"))
    }

    @discardableResult
    private func writeClip(isCut: Bool) -> Bool {
        let roots = selectedRootIndices
        guard !roots.isEmpty else { return false }
        let copied = roots.flatMap { Array(tasks[subtreeRange(at: $0)]) }
        let ids = Set(copied.map(\.id))
        let used = assignments.filter { ids.contains($0.taskId) }
        let clip = TaskClip(
            isCut: isCut,
            tasks: copied,
            rootIds: roots.map { tasks[$0].id },
            dependencies: dependencies.filter { ids.contains($0.predecessorId) || ids.contains($0.successorId) },
            assignments: used,
            resources: resources.filter { r in used.contains { $0.resourceId == r.id } }
        )
        guard let data = try? JSONEncoder().encode(clip) else { return false }
        pasteboard.clearContents()
        pasteboard.setData(data, forType: Self.clipType)
        pasteboard.setString(plainText(of: copied), forType: .string)
        return true
    }

    /// Tab-separated rows for Excel, Numbers or a mail.
    func plainText(of tasks: [TaskItem]) -> String {
        let rows = tasks.map { t in
            [
                t.wbsCode, t.name.replacingOccurrences(of: "[\\t\\r\\n]+", with: " ", options: .regularExpression),
                DurationAndPredecessorParser.formatDuration(t.durationMinutes, hoursPerDay: project.hoursPerDay),
                DateText.format(t.startDate), DateText.format(t.endDate), "\(NumberText.format(t.percentComplete))%"
            ].joined(separator: "\t")
        }
        return ([L("WBS\tGörev Adı\tSüre\tBaşlangıç\tBitiş\t%")] + rows).joined(separator: "\n")
    }

    /// Inserts the copied tasks below the selection, on its level.
    public func pasteTasks() {
        guard let data = pasteboard.data(forType: Self.clipType),
              let clip = try? JSONDecoder().decode(TaskClip.self, from: data), !clip.tasks.isEmpty else { return }
        recordUndo(L("Yapıştır"))

        // Cut tasks return as the same tasks. Pasted once more, or after undoing the cut, they are copies.
        let existing = Set(tasks.map(\.id))
        let isMove = clip.isCut && !clip.tasks.contains { existing.contains($0.id) }
        let newIds = Dictionary(
            clip.tasks.map { ($0.id, isMove ? $0.id : UUID().uuidString) }, uniquingKeysWith: { first, _ in first }
        )
        let last = selectedRootIndices.last
        let level = last.map { tasks[$0].outlineLevel } ?? 0
        let insertion = last.map { subtreeRange(at: $0).upperBound } ?? tasks.count

        var pasted = clip.tasks
        let roots = Set(clip.rootIds)
        var delta = 0
        for i in pasted.indices {
            if roots.contains(pasted[i].id) { delta = level - pasted[i].outlineLevel }
            pasted[i].outlineLevel += delta
            pasted[i].id = newIds[pasted[i].id] ?? UUID().uuidString
            pasted[i].parentId = nil // set by rebuildHierarchy()
            if pasted[i].projectId != project.id { pasted[i].calendarId = nil }
            pasted[i].projectId = project.id
            if !isMove { pasted[i].resetProgress() }
        }
        tasks.insert(contentsOf: pasted, at: insertion)
        rebuildHierarchy()

        let present = Set(tasks.map(\.id))
        for dep in clip.dependencies {
            // Links to tasks that were not copied only return when the tasks were moved
            let p = newIds[dep.predecessorId] ?? (isMove ? dep.predecessorId : "")
            let s = newIds[dep.successorId] ?? (isMove ? dep.successorId : "")
            guard present.contains(p), present.contains(s),
                  !dependencies.contains(where: { $0.predecessorId == p && $0.successorId == s }) else { continue }
            dependencies.append(TaskDependency(projectId: project.id, predecessorId: p, successorId: s, type: dep.type, lagMinutes: dep.lagMinutes))
        }

        var resourceIds: [String: String] = [:]
        for resource in clip.resources {
            if let known = resources.first(where: { $0.id == resource.id })
                ?? resources.first(where: { $0.name == resource.name && $0.resourceType == resource.resourceType }) {
                resourceIds[resource.id] = known.id
            } else {
                var added = resource
                added.projectId = project.id
                added.calendarId = nil
                resources.append(added)
                resourceIds[resource.id] = added.id
            }
        }
        assignments += clip.assignments.compactMap { asg in
            guard let task = newIds[asg.taskId], let resource = resourceIds[asg.resourceId] else { return nil }
            return ResourceAssignment(taskId: task, resourceId: resource, units: asg.units)
        }

        let pastedRoots = clip.rootIds.compactMap { newIds[$0] }
        showAdded(pastedRoots)
        select(Set(pastedRoots), primary: pastedRoots.first)
        Task { await rescheduleAndPersist() }
    }
}
