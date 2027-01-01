import AppKit
import ProjeMACCore
import SwiftUI

final class KeyboardWBSTableView: NSTableView {
    var onIndent: (() -> Void)?
    var onOutdent: (() -> Void)?
    var onDelete: (() -> Void)?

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
        super.keyDown(with: event)
    }
}

struct WBSTableView: NSViewRepresentable {
    @ObservedObject var vm: ProjectViewModel
    static let rowHeight: CGFloat = 32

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
        table.allowsColumnReordering = true
        table.allowsColumnResizing = true
        table.columnAutoresizingStyle = .noColumnAutoresizing
        table.headerView?.frame.size.height = GanttTimelineHeader.height

        let columns: [(String, String, CGFloat)] = [
            ("id", "#", 28),
            ("info", "!", 24),
            ("wbs", "WBS", 42),
            ("name", "Görev Adı", 196),
            ("duration", "Süre", 44),
            ("start", "Başlangıç", 76),
            ("end", "Bitiş", 76),
            ("preds", "Öncüller", 60),
            ("pct", "%", 42),
            ("cost", "Maliyet", 78)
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
            context.coordinator.reload(selecting: selectedRow)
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

        var isEditingCell: Bool {
            guard let table = tableView,
                  let editor = table.window?.firstResponder as? NSTextView, editor.isFieldEditor,
                  let field = editor.delegate as? NSView else { return false }
            return field.isDescendant(of: table)
        }

        func reload(selecting row: Int?) {
            guard let table = tableView else { return }
            needsReload = false
            isReloading = true
            table.reloadData()
            if let row {
                table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
            }
            isReloading = false
        }

        private let dateFormatter: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "dd.MM.yyyy"
            f.timeZone = TimeZone(secondsFromGMT: 0)
            return f
        }()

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
            vm.visibleTasks.count
        }

        func tableViewSelectionDidChange(_ notification: Notification) {
            guard !isReloading, let table = tableView else { return }
            let row = table.selectedRow
            let list = vm.visibleTasks
            if row >= 0 && row < list.count {
                vm.selectedTaskId = list[row].id
            }
        }

        func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
            let id = NSUserInterfaceItemIdentifier("task-row")
            let view = tableView.makeView(withIdentifier: id, owner: self) as? TaskRowView ?? TaskRowView()
            view.identifier = id
            let list = vm.visibleTasks
            view.isCriticalTask = row < list.count && vm.showsAsCritical(list[row])
            return view
        }

        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            let list = vm.visibleTasks
            guard row < list.count, let colId = tableColumn?.identifier.rawValue else { return nil }
            let task = list[row]
            let rowMap = vm.rowNumberMap()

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
                tf.stringValue = hasViolation ? "⚠️" : (hasConstraint ? "📌" : (task.notes?.isEmpty == false ? "📝" : ""))
                tf.alignment = .center
            case "wbs":
                tf.stringValue = task.wbsCode
                tf.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
                tf.textColor = .secondaryLabelColor
            case "name":
                let indent = String(repeating: "   ", count: task.outlineLevel)
                let prefix = task.taskType == .milestone ? "◆ " : (isSummary ? "▾ " : "")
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
                tf.stringValue = dateFormatter.string(from: Date(timeIntervalSince1970: TimeInterval(task.startDate)))
                tf.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            case "end":
                tf.stringValue = dateFormatter.string(from: Date(timeIntervalSince1970: TimeInterval(task.endDate)))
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
                tf.stringValue = "\(Int(task.percentComplete))%"
                tf.alignment = .right
                tf.isEditable = !isSummary
            case "cost":
                let total = task.fixedCost + task.calculatedCost
                tf.stringValue = CurrencyText.format(total, currencyCode: vm.project.currencyCode)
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
                    self.reload(selecting: self.vm.visibleTasks.firstIndex { $0.id == self.vm.selectedTaskId })
                }
            }
            let row = table.row(for: tf)
            let col = table.column(for: tf)
            let list = vm.visibleTasks
            guard row >= 0 && row < list.count && col >= 0 && col < table.tableColumns.count else { return }

            let task = list[row]
            let colId = table.tableColumns[col].identifier.rawValue
            let raw = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

            switch colId {
            case "name":
                let cleaned = raw.replacingOccurrences(of: "^[◆▾]\\s*", with: "", options: .regularExpression)
                if !cleaned.isEmpty { vm.updateTaskName(id: task.id, name: cleaned) }
            case "duration":
                vm.updateTaskDuration(id: task.id, text: raw)
            case "preds":
                vm.updatePredecessors(for: task.id, text: raw)
            case "pct":
                let digits = raw.replacingOccurrences(of: "%", with: "")
                if let val = Double(digits) { vm.setPercentComplete(id: task.id, percent: val) }
            default:
                break
            }
        }
    }
}
