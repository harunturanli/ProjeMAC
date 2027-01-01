import Foundation
import ProjeMACCore

/// Collapsing, moving and duplicating rows, and typing dates.
extension ProjectViewModel {
    /// Leaves out everything below a collapsed summary task.
    static func withoutCollapsedRows(_ tasks: [TaskItem]) -> [TaskItem] {
        var hiddenBelow: Int?
        return tasks.filter { task in
            if let level = hiddenBelow {
                if task.outlineLevel > level { return false }
                hiddenBelow = nil
            }
            if task.isCollapsed && task.taskType == .summary { hiddenBelow = task.outlineLevel }
            return true
        }
    }

    /// The task at `start` and everything below it.
    func subtreeRange(at start: Int) -> Range<Int> {
        let level = tasks[start].outlineLevel
        let end = tasks[(start + 1)...].firstIndex { $0.outlineLevel <= level } ?? tasks.endIndex
        return start..<end
    }

    // MARK: Selection

    /// Selects several tasks; `primary` is the one shown in the inspector.
    public func select(_ ids: Set<String>, primary: String?) {
        let shown = primary.flatMap { ids.contains($0) ? $0 : nil } ?? tasks.first { ids.contains($0.id) }?.id
        if selectedTaskId != shown { selectedTaskId = shown }
        if selectedTaskIds != ids { selectedTaskIds = ids }
    }

    /// Selected tasks in row order, without those that are below another selected task.
    var selectedRootIndices: [Int] {
        var result: [Int] = []
        var covered = 0
        for i in tasks.indices where i >= covered && selectedTaskIds.contains(tasks[i].id) {
            result.append(i)
            covered = subtreeRange(at: i).upperBound
        }
        return result
    }

    // MARK: Collapse

    public func setCollapsed(_ collapsed: Bool, id: String) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }),
              tasks[idx].taskType == .summary, tasks[idx].isCollapsed != collapsed else { return }
        tasks[idx].isCollapsed = collapsed
        outlineViewChanged()
    }

    public func setAllCollapsed(_ collapsed: Bool) {
        let affected = tasks.indices.filter { tasks[$0].taskType == .summary && tasks[$0].isCollapsed != collapsed }
        guard !affected.isEmpty else { return }
        for i in affected { tasks[i].isCollapsed = collapsed }
        outlineViewChanged()
    }

    /// Saved with the project, but not an undo step: it changes no data.
    private func outlineViewChanged() {
        selectVisibleAncestor()
        markUserChange()
        Task { await rescheduleAndPersist() }
    }

    /// When a selected row is hidden by a collapsed summary, selects that summary.
    func selectVisibleAncestor() {
        let rows = Set(Self.withoutCollapsedRows(tasks).map(\.id))
        func visible(_ id: String) -> String {
            var task = tasks.first { $0.id == id }
            while let t = task, !rows.contains(t.id) { task = tasks.first { $0.id == t.parentId } }
            return task?.id ?? id
        }
        guard !selectedTaskIds.isSubset(of: rows) else { return }
        select(Set(selectedTaskIds.map(visible)), primary: selectedTaskId.map(visible))
    }

    /// Expands every summary above the task.
    func reveal(_ id: String) {
        var parent = tasks.first { $0.id == id }?.parentId
        while let pid = parent, let i = tasks.firstIndex(where: { $0.id == pid }) {
            if tasks[i].isCollapsed { tasks[i].isCollapsed = false }
            parent = tasks[i].parentId
        }
    }

    // MARK: Move

    /// Index of the neighbour on the same level under the same parent.
    private func siblingIndex(of idx: Int, up: Bool) -> Int? {
        let parent = tasks[idx].parentId
        if up { return tasks[..<idx].lastIndex { $0.parentId == parent } }
        let next = subtreeRange(at: idx).upperBound
        return next < tasks.count && tasks[next].parentId == parent ? next : nil
    }

    /// The selected rows as one block and the sibling they would change places with.
    private func moveStep(up: Bool) -> (block: Range<Int>, other: Range<Int>)? {
        let roots = selectedRootIndices
        guard let first = roots.first, let last = roots.last else { return nil }
        // Only neighbours under the same parent can move together
        for (a, b) in zip(roots, roots.dropFirst()) where siblingIndex(of: a, up: false) != b { return nil }
        guard let other = siblingIndex(of: up ? first : last, up: up) else { return nil }
        return (first..<subtreeRange(at: last).upperBound, subtreeRange(at: other))
    }

    public func canMoveSelectedTask(up: Bool) -> Bool { moveStep(up: up) != nil }

    public func moveSelectedTask(up: Bool) {
        guard let (block, other) = moveStep(up: up) else { return }
        recordUndo(up ? "Yukarı Taşı" : "Aşağı Taşı")
        let upper = up ? other : block
        let lower = up ? block : other
        tasks.replaceSubrange(upper.lowerBound..<lower.upperBound, with: Array(tasks[lower]) + Array(tasks[upper]))
        Task { await rescheduleAndPersist() }
    }

    /// Where dragged rows would land; nil when nothing would change.
    private func moveResult(ids: Set<String>, before targetId: String?) -> [TaskItem]? {
        guard filterMode == .all else { return nil }
        var blocks: [[TaskItem]] = []
        var covered = 0
        for i in tasks.indices where i >= covered && ids.contains(tasks[i].id) {
            let range = subtreeRange(at: i)
            blocks.append(Array(tasks[range]))
            covered = range.upperBound
        }
        guard let first = blocks.first?.first else { return nil }
        let moving = Set(blocks.joined().map(\.id))
        let rootIds = Set(blocks.compactMap(\.first?.id))
        // Dropping above a moved root means: above the next row that stays. Inside a moved task is impossible.
        var anchor = targetId
        if let target = targetId, moving.contains(target) {
            guard rootIds.contains(target), let t = tasks.firstIndex(where: { $0.id == target }) else { return nil }
            anchor = tasks[t...].first { !moving.contains($0.id) }?.id
        }
        var result = tasks.filter { !moving.contains($0.id) }
        let insertion = anchor.flatMap { a in result.firstIndex { $0.id == a } } ?? result.count

        // Keep the level where the surrounding rows allow it
        let rows = Self.withoutCollapsedRows(result)
        let below = insertion < result.count ? result[insertion] : nil
        let above = (below.flatMap { b in rows.firstIndex { $0.id == b.id } } ?? rows.count) - 1
        var deepest = 0
        if above >= 0 {
            let row = rows[above]
            deepest = row.outlineLevel + (row.taskType == .summary && !row.isCollapsed ? 1 : 0)
        }
        // All moved rows become siblings
        let level = max(below?.outlineLevel ?? 0, min(deepest, first.outlineLevel))
        let moved = blocks.flatMap { block in
            block.map { task in
                var t = task
                t.outlineLevel += level - block[0].outlineLevel
                return t
            }
        }
        result.insert(contentsOf: moved, at: insertion)
        return result == tasks ? nil : result
    }

    public func canMoveTasks(ids: Set<String>, before targetId: String?) -> Bool {
        moveResult(ids: ids, before: targetId) != nil
    }

    /// Moves tasks with everything below them above `targetId`, or to the end.
    public func moveTasks(ids: Set<String>, before targetId: String?) {
        guard let moved = moveResult(ids: ids, before: targetId) else { return }
        recordUndo("Görevi Taşı")
        tasks = moved
        rebuildHierarchy()
        select(ids, primary: selectedTaskId)
        for id in ids { reveal(id) }
        Task { await rescheduleAndPersist() }
    }

    // MARK: Duplicate

    /// Copies the selected tasks with their subtasks, the links among them and their resources.
    public func duplicateSelectedTask() {
        let roots = selectedRootIndices
        guard !roots.isEmpty else { return }
        recordUndo("Çoğalt")
        let ranges = roots.map { subtreeRange(at: $0) }
        let newIds = Dictionary(uniqueKeysWithValues: ranges.joined().map { (tasks[$0].id, UUID().uuidString) })
        let copiedRoots = roots.compactMap { newIds[tasks[$0].id] }
        // From the bottom up, so that earlier positions stay valid
        for range in ranges.reversed() {
            var copies = Array(tasks[range])
            for i in copies.indices {
                copies[i].id = newIds[copies[i].id] ?? UUID().uuidString
                if let pid = copies[i].parentId, let newParent = newIds[pid] { copies[i].parentId = newParent }
                copies[i].resetProgress()
            }
            copies[0].name += " (kopya)"
            tasks.insert(contentsOf: copies, at: range.upperBound)
        }
        dependencies += dependencies.compactMap { dep in
            guard let p = newIds[dep.predecessorId], let s = newIds[dep.successorId] else { return nil }
            return TaskDependency(projectId: dep.projectId, predecessorId: p, successorId: s, type: dep.type, lagMinutes: dep.lagMinutes)
        }
        assignments += assignments.compactMap { asg in
            newIds[asg.taskId].map { ResourceAssignment(taskId: $0, resourceId: asg.resourceId, units: asg.units) }
        }
        select(Set(copiedRoots), primary: copiedRoots.first)
        Task { await rescheduleAndPersist() }
    }

    // MARK: Typed dates

    private func typedDay(_ text: String, near epoch: Int64) -> Int64? {
        let year = Int(DateText.format(epoch).suffix(4)) ?? 2000
        guard let day = DateText.parse(text, defaultYear: year) else {
            showToast("Tarih anlaşılamadı: \(text). Örnek: 15.01.2027")
            return nil
        }
        return day
    }

    public func updateTaskStart(id: String, text: String) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }), tasks[idx].taskType != .summary,
              let day = typedDay(text, near: tasks[idx].startDate),
              !DateText.isSameDay(day, tasks[idx].startDate) else { return }
        recordUndo("Başlangıç Değiştir")
        let start = activeCalendarCalculator.nextWorkingStart(from: day)
        let old = tasks[idx].constraintType
        if tasks[idx].schedulingMode == .manual {
            tasks[idx].startDate = start
        } else {
            if old != .MSO { tasks[idx].constraintType = .SNET }
            tasks[idx].constraintDate = start
        }
        let replaced = tasks[idx].constraintType != old && old != .ASAP ? " Önceki kısıt (\(old.rawValue)) kaldırıldı." : ""
        Task {
            await rescheduleAndPersist()
            guard let task = tasks.first(where: { $0.id == id }) else { return }
            if !DateText.isSameDay(task.startDate, day) {
                showToast("Başlangıç \(DateText.format(task.startDate)) oldu: yazılan gün tatil ya da öncüller veya proje başlangıcı izin vermiyor.\(replaced)")
            } else if !replaced.isEmpty {
                showToast(replaced.trimmingCharacters(in: .whitespaces))
            }
        }
    }

    /// Changes the duration, like dragging the right end of the bar. A milestone moves instead.
    public func updateTaskEnd(id: String, text: String) {
        guard let task = tasks.first(where: { $0.id == id }), task.taskType != .summary else { return }
        if task.taskType == .milestone { return updateTaskStart(id: id, text: text) }
        guard let day = typedDay(text, near: task.endDate), !DateText.isSameDay(day, task.endDate) else { return }
        let calendar = activeCalendarCalculator
        let end = calendar.previousWorkingEnd(from: day + 86_400)
        let minutes = end > task.startDate ? calendar.workingMinutesBetween(start: task.startDate, end: end) : 0
        guard minutes > 0 else {
            showToast("Bitiş, başlangıçtan (\(DateText.format(task.startDate))) önce olamaz.")
            return
        }
        guard minutes != task.durationMinutes else {
            showToast("\(DateText.format(day)) tatil; bitiş \(DateText.format(task.endDate)) olarak kaldı.")
            return
        }
        updateTaskDurationMinutes(id: id, minutes: minutes)
        if !DateText.isSameDay(end, day) { showToast("\(DateText.format(day)) tatil; bitiş \(DateText.format(end)) oldu.") }
    }
}

extension TaskItem {
    /// A copy is new work.
    mutating func resetProgress() {
        percentComplete = 0
        actualStart = nil
        actualFinish = nil
        actualCost = 0
        createdAt = Int64(Date().timeIntervalSince1970)
    }
}
