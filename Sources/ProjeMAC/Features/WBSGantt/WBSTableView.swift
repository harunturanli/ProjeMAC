import AppKit
import ProjeMACCore
import SwiftUI

final class KeyboardWBSTableView: NSTableView, NSMenuItemValidation {
    weak var vm: ProjectViewModel?

    // Edit menu. While a cell is being edited its text editor answers these instead.
    @objc func copy(_ sender: Any?) { vm?.copySelectedTasks() }
    @objc func cut(_ sender: Any?) { vm?.cutSelectedTasks() }
    @objc func paste(_ sender: Any?) { vm?.pasteTasks() }
    @objc func delete(_ sender: Any?) { vm?.deleteSelectedTask() }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(paste(_:)): return vm?.canPasteTasks == true
        case #selector(copy(_:)), #selector(cut(_:)), #selector(delete(_:)): return vm?.selectedTaskIds.isEmpty == false
        case #selector(selectAll(_:)): return numberOfRows > 0
        default: return true
        }
    }

    /// Shortcuts should work in a new window without clicking the table first.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            guard let self, let window = self.window, window.firstResponder === window else { return }
            window.makeFirstResponder(self)
        }
    }

    var onIndent: (() -> Void)?
    var onOutdent: (() -> Void)?
    var onDelete: (() -> Void)?
    /// Left and right arrow on a summary row
    var onSetCollapsed: ((Bool) -> Void)?
    /// Returns true when the click hit the disclosure arrow of the row.
    var onClick: ((_ row: Int, _ point: NSPoint) -> Bool)?
    var menuForRow: ((Int) -> NSMenu?)?

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let row = row(at: point)
        if row >= 0, event.modifierFlags.isDisjoint(with: [.control, .command, .shift]), onClick?(row, point) == true {
            return
        }
        super.mouseDown(with: event)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let row = row(at: convert(event.locationInWindow, from: nil))
        guard row >= 0 else { return nil }
        window?.makeFirstResponder(self) // finishes typing in a cell
        if !selectedRowIndexes.contains(row) {
            selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        }
        return menuForRow?(row)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 48 { // Tab
            if event.modifierFlags.contains(.shift) {
                onOutdent?()
            } else {
                onIndent?()
            }
            return
        }
        if event.keyCode == 51 || event.keyCode == 117 { // Backspace / Forward Delete
            if currentEditor() == nil {
                onDelete?()
                return
            }
        }
        if event.keyCode == 123 || event.keyCode == 124, event.modifierFlags.isDisjoint(with: [.control, .command, .option, .shift]) {
            onSetCollapsed?(event.keyCode == 123)
            return
        }
        super.keyDown(with: event)
    }
}

struct WBSTableView: NSViewRepresentable {
    @ObservedObject var vm: ProjectViewModel
    static let rowHeight: CGFloat = 32
    static let rowDragType = NSPasteboard.PasteboardType("com.projemac.task-row")

    func makeCoordinator() -> Coordinator { Coordinator(vm: vm) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = true
        scroll.clipsToBounds = true

        let table = KeyboardWBSTableView()
        // The automatic style can add padding above the first row, which would shift the rows against the Gantt.
        table.style = .fullWidth
        table.rowHeight = Self.rowHeight
        table.intercellSpacing = NSSize(width: 4, height: 0)
        table.usesAlternatingRowBackgroundColors = false
        table.gridStyleMask = .solidHorizontalGridLineMask
        table.allowsMultipleSelection = true
        table.vm = vm
        table.allowsColumnReordering = true
        table.allowsColumnResizing = true
        table.columnAutoresizingStyle = .noColumnAutoresizing
        table.headerView?.frame.size.height = GanttTimelineHeader.height

        let (durationWidth, dateWidth, predecessorsWidth): (CGFloat, CGFloat, CGFloat) = switch AppLanguage.current {
        case .turkish: (44, 76, 60)
        case .english: (54, 82, 84)
        case .german: (44, 76, 64)
        case .french: (44, 76, 86)
        }
        let dayWidth = vm.formats.datePattern.contains("MMM") ? 82 : dateWidth
        let columns: [(String, String, CGFloat)] = [
            ("id", "#", 28),
            ("info", "!", 24),
            ("wbs", L("WBS"), 42),
            ("name", L("Görev Adı"), 196),
            ("duration", L("Süre"), durationWidth),
            ("start", L("Başlangıç"), dayWidth),
            ("end", L("Bitiş"), dayWidth),
            ("preds", L("Öncüller"), predecessorsWidth),
            ("pct", "%", 42),
            ("cost", L("Maliyet"), 78)
        ]

        for (cid, title, width) in columns {
            let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(cid))
            col.title = title
            col.width = width
            col.minWidth = 24
            table.addTableColumn(col)
        }

        table.delegate = context.coordinator
        table.dataSource = context.coordinator
        table.onIndent = { Task { @MainActor in vm.indentSelectedTask() } }
        table.onOutdent = { Task { @MainActor in vm.outdentSelectedTask() } }
        table.onDelete = { Task { @MainActor in vm.deleteSelectedTask() } }

        table.onSetCollapsed = { collapsed in
            if let id = vm.selectedTaskId { vm.setCollapsed(collapsed, id: id) }
        }
        table.onClick = { [weak coordinator = context.coordinator] row, point in
            coordinator?.toggleCollapse(row: row, at: point) ?? false
        }
        table.menuForRow = { _ in TaskContextMenu.make(for: vm) }
        table.registerForDraggedTypes([Self.rowDragType])
        table.setDraggingSourceOperationMask(.move, forLocal: true)
        table.setDraggingSourceOperationMask([], forLocal: false)
        table.draggingDestinationFeedbackStyle = .gap

        scroll.documentView = table
        scroll.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.scrollDidChange(_:)),
            name: NSView.boundsDidChangeNotification,
            object: scroll.contentView
        )

        context.coordinator.tableView = table
        context.coordinator.scrollView = scroll
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let table = context.coordinator.tableView else { return }
        context.coordinator.vm = vm

        // Toggle WBS column visibility
        if let wbsCol = table.tableColumn(withIdentifier: NSUserInterfaceItemIdentifier("wbs")) {
            wbsCol.isHidden = !vm.showWBSCodes
        }

        let visible = vm.visibleTasks
        let selectedRow = visible.firstIndex(where: { $0.id == vm.selectedTaskId })

        // Reloading would throw away the text being typed; controlTextDidEndEditing catches up later.
        if context.coordinator.isEditingCell {
            context.coordinator.needsReload = true
        } else {
            context.coordinator.showChanges()
        }

        // Bring a task selected elsewhere (command palette, Gantt) into view
        if context.coordinator.lastSelectedTaskId != vm.selectedTaskId {
            context.coordinator.lastSelectedTaskId = vm.selectedTaskId
            if let row = selectedRow {
                DispatchQueue.main.async { [weak table] in
                    guard let table, row < table.numberOfRows else { return }
                    table.scrollRowToVisible(row)
                }
            }
        }

        // Sync vertical scroll from Gantt if changed externally
        let headerInset = scroll.contentView.contentInsets.top
        let curY = scroll.contentView.bounds.origin.y + headerInset
        if abs(curY - vm.syncedScrollY) > 1.5 {
            context.coordinator.isSyncingScroll = true
            scroll.contentView.scroll(to: NSPoint(x: scroll.contentView.bounds.origin.x, y: vm.syncedScrollY - headerInset))
            scroll.reflectScrolledClipView(scroll.contentView)
            context.coordinator.isSyncingScroll = false
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
        var vm: ProjectViewModel
        weak var tableView: NSTableView?
        weak var scrollView: NSScrollView?
        var isReloading = false
        var isSyncingScroll = false
        var needsReload = false
        var lastSelectedTaskId: String?
        /// The rows as the table shows them; they stay the same while a cell is edited.
        private(set) var rows: [TaskItem] = []
        private var rowNumbers: [String: Int] = [:]

        var isEditingCell: Bool {
            guard let table = tableView,
                  let editor = table.window?.firstResponder as? NSTextView, editor.isFieldEditor,
                  let field = editor.delegate as? NSView else { return false }
            return field.isDescendant(of: table)
        }

        /// Everything the cells show.
        private struct Content: Equatable {
            var rows: [TaskItem]
            var rowNumbers: [String: Int]
            var dependencies: [TaskDependency]
            var violations: [ScheduleViolation]
            var overloads: [ResourceOverload]
            var currency: String
            var region: RegionalSettings
            var hoursPerDay: Double
            var highlightCritical: Bool
        }
        private var shown: Content?

        private func currentContent() -> Content {
            Content(
                rows: vm.visibleTasks, rowNumbers: vm.rowNumberMap(), dependencies: vm.dependencies, violations: vm.violations,
                overloads: vm.overloads,
                currency: vm.project.currencyCode, region: vm.region, hoursPerDay: vm.project.hoursPerDay, highlightCritical: vm.highlightCriticalPath
            )
        }

        /// Reloading on every change would make the table forget where a Shift selection started.
        func showChanges() {
            if needsReload || shown != currentContent() { reload() } else { showSelection() }
        }

        func reload() {
            guard let table = tableView else { return }
            needsReload = false
            let content = currentContent()
            shown = content
            rows = content.rows
            rowNumbers = content.rowNumbers
            isReloading = true
            table.reloadData()
            isReloading = false
            showSelection()
        }

        private func showSelection() {
            guard let table = tableView else { return }
            let wanted = IndexSet(rows.indices.filter { vm.selectedTaskIds.contains(rows[$0].id) })
            guard table.selectedRowIndexes != wanted else { return }
            isReloading = true
            table.selectRowIndexes(wanted, byExtendingSelection: false)
            isReloading = false
        }

        private static func prefix(for task: TaskItem) -> String {
            switch task.taskType {
            case .milestone: return "◆ "
            case .summary: return task.isCollapsed ? "▸ " : "▾ "
            case .task: return ""
            }
        }

        private func percentText(_ task: TaskItem) -> String { "\(vm.formats.number(task.percentComplete))%" }

        private static func indent(for task: TaskItem) -> String { String(repeating: "   ", count: task.outlineLevel) }

        func toggleCollapse(row: Int, at point: NSPoint) -> Bool {
            guard let table = tableView, row < rows.count, rows[row].taskType == .summary else { return false }
            let column = table.column(withIdentifier: NSUserInterfaceItemIdentifier("name"))
            let cell = table.frameOfCell(atColumn: column, row: row)
            let arrow = (Self.indent(for: rows[row]) + Self.prefix(for: rows[row])) as NSString
            let width = arrow.size(withAttributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold)]).width + 4
            guard point.x >= cell.minX, point.x <= cell.minX + width else { return false }
            let task = rows[row]
            table.window?.makeFirstResponder(table) // finishes typing in a cell
            vm.setCollapsed(!task.isCollapsed, id: task.id)
            return true
        }

        // MARK: Drag to reorder

        func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
            guard vm.filterMode == .all, row < rows.count else { return nil }
            let item = NSPasteboardItem()
            item.setString(rows[row].id, forType: WBSTableView.rowDragType)
            return item
        }

        private func move(for info: NSDraggingInfo, row: Int) -> (ids: Set<String>, before: String?)? {
            let ids = (info.draggingPasteboard.pasteboardItems ?? []).compactMap { $0.string(forType: WBSTableView.rowDragType) }
            guard (info.draggingSource as? NSTableView) === tableView, !ids.isEmpty else { return nil }
            return (Set(ids), row >= 0 && row < rows.count ? rows[row].id : nil)
        }

        func tableView(
            _ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int,
            proposedDropOperation operation: NSTableView.DropOperation
        ) -> NSDragOperation {
            tableView.setDropRow(row < 0 ? rows.count : row, dropOperation: .above)
            guard let move = move(for: info, row: row), vm.canMoveTasks(ids: move.ids, before: move.before) else { return [] }
            return .move
        }

        func tableView(
            _ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int, dropOperation: NSTableView.DropOperation
        ) -> Bool {
            guard let move = move(for: info, row: row), vm.canMoveTasks(ids: move.ids, before: move.before) else { return false }
            vm.moveTasks(ids: move.ids, before: move.before)
            return true
        }

        init(vm: ProjectViewModel) { self.vm = vm }

        @objc func scrollDidChange(_ notification: Notification) {
            guard !isSyncingScroll, let clip = scrollView?.contentView else { return }
            // At the top the clip view sits at -headerInset, because the header floats over the rows.
            let y = max(0, clip.bounds.origin.y + clip.contentInsets.top)
            if abs(vm.syncedScrollY - y) > 1.5 {
                vm.syncedScrollY = y
            }
        }

        func numberOfRows(in tableView: NSTableView) -> Int {
            rows.count
        }

        func tableViewSelectionDidChange(_ notification: Notification) {
            guard !isReloading, let table = tableView else { return }
            let selected = table.selectedRowIndexes.filter { $0 < rows.count }
            guard !selected.isEmpty else { return }
            let row = table.selectedRow
            vm.select(Set(selected.map { rows[$0].id }), primary: row >= 0 && row < rows.count ? rows[row].id : nil)
        }

        func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
            let id = NSUserInterfaceItemIdentifier("task-row")
            let view = tableView.makeView(withIdentifier: id, owner: self) as? TaskRowView ?? TaskRowView()
            view.identifier = id
            let list = rows
            view.isCriticalTask = row < list.count && vm.showsAsCritical(list[row])
            return view
        }

        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            let list = rows
            guard row < list.count, let colId = tableColumn?.identifier.rawValue else { return nil }
            let task = list[row]
            let rowMap = rowNumbers

            let cellId = NSUserInterfaceItemIdentifier("cell-\(colId)")
            let tf: NSTextField
            if let reused = tableView.makeView(withIdentifier: cellId, owner: self) as? NSTextField {
                tf = reused
            } else {
                tf = CenteredTextField()
                tf.identifier = cellId
                tf.isBordered = false
                tf.drawsBackground = false
                tf.lineBreakMode = .byTruncatingTail
                tf.delegate = self
            }

            let isSummary = task.taskType == .summary
            tf.font = isSummary
                ? NSFont.systemFont(ofSize: 12, weight: .semibold)
                : NSFont.systemFont(ofSize: 12, weight: .regular)
            tf.textColor = .labelColor
            tf.tag = row
            tf.isEditable = false

            switch colId {
            case "id":
                tf.stringValue = "\(rowMap[task.id] ?? (row + 1))"
                tf.alignment = .right
                tf.textColor = .secondaryLabelColor
            case "info":
                let hasViolation = vm.violations.contains { $0.taskIds.contains(task.id) }
                let hasConstraint = task.constraintType != .ASAP
                let overload = vm.overloads.first { $0.taskIds.contains(task.id) }
                tf.toolTip = hasViolation ? L("Çizelge çakışması") : overload.map { o in
                    "\(o.isLeave ? L("İzin çakışması") : L("Aşırı yük")), \(vm.resources.first { $0.id == o.resourceId }?.name ?? ""): \(vm.describe(o))"
                } ?? (hasConstraint ? L("Kısıt: \(task.constraintType.title)\(task.constraintDate.map { " " + vm.formats.date($0) } ?? "")") : nil)
                tf.stringValue = hasViolation ? "⚠️" : overload != nil ? (overload?.isLeave == true ? "🌴" : "👥") : (hasConstraint ? "📌" : (task.notes?.isEmpty == false ? "📝" : ""))
                tf.alignment = .center
            case "wbs":
                tf.stringValue = task.wbsCode
                tf.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
                tf.textColor = .secondaryLabelColor
            case "name":
                let indent = Self.indent(for: task)
                let prefix = Self.prefix(for: task)
                let text = NSMutableAttributedString(string: "\(indent)\(prefix)\(task.name)")
                let all = NSRange(location: 0, length: text.length)
                let paragraph = NSMutableParagraphStyle()
                paragraph.lineBreakMode = .byTruncatingTail
                text.addAttributes(
                    [.font: tf.font ?? .systemFont(ofSize: 12), .foregroundColor: NSColor.labelColor, .paragraphStyle: paragraph],
                    range: all
                )
                if task.taskType == .milestone {
                    text.addAttribute(.foregroundColor, value: NSColor.systemOrange, range: NSRange(location: indent.utf16.count, length: 1))
                }
                tf.attributedStringValue = text
                tf.isEditable = true
            case "duration":
                tf.stringValue = DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: vm.project.hoursPerDay)
                tf.alignment = .right
                tf.isEditable = !isSummary
            case "start":
                tf.stringValue = vm.formats.date(task.startDate)
                tf.isEditable = !isSummary
                tf.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            case "end":
                tf.stringValue = vm.formats.date(task.endDate)
                tf.isEditable = !isSummary
                tf.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            case "preds":
                tf.stringValue = DurationAndPredecessorParser.formatPredecessors(
                    for: task.id,
                    dependencies: vm.dependencies,
                    rowNumberByTaskId: rowMap,
                    hoursPerDay: vm.project.hoursPerDay
                )
                tf.isEditable = !isSummary
            case "pct":
                tf.stringValue = percentText(task)
                tf.alignment = .right
                tf.isEditable = !isSummary
            case "cost":
                let total = task.fixedCost + task.calculatedCost
                tf.stringValue = vm.formats.money(total, currencyCode: vm.project.currencyCode)
                tf.alignment = .right
            default:
                tf.stringValue = ""
            }
            return tf
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            guard let tf = obj.object as? NSTextField,
                  let table = tableView else { return }
            // The editor leaves plain text behind; reloading brings back the formatting of the cell.
            needsReload = true
            defer {
                // Show what changed (or was rejected) meanwhile, unless editing moved on to another cell.
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.needsReload, !self.isEditingCell else { return }
                    self.reload()
                }
            }
            let row = table.row(for: tf)
            let col = table.column(for: tf)
            let list = rows
            guard row >= 0 && row < list.count && col >= 0 && col < table.tableColumns.count else { return }

            let task = list[row]
            let colId = table.tableColumns[col].identifier.rawValue
            let raw = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

            switch colId {
            case "name":
                let cleaned = raw.replacingOccurrences(of: "^[◆▾▸]\\s*", with: "", options: .regularExpression)
                vm.updateTaskName(id: task.id, name: cleaned)
            case "duration":
                vm.updateTaskDuration(id: task.id, text: raw)
            case "start":
                vm.updateTaskStart(id: task.id, text: raw)
            case "end":
                vm.updateTaskEnd(id: task.id, text: raw)
            case "preds":
                vm.updatePredecessors(for: task.id, text: raw)
            case "pct":
                if raw != percentText(task) { vm.updatePercent(id: task.id, text: raw) }
            default:
                break
            }
        }
    }
}
