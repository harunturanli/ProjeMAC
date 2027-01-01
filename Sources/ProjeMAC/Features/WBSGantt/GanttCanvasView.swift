import AppKit
import ProjeMACCore
import SwiftUI

struct GanttCanvasView: View {
    @ObservedObject var vm: ProjectViewModel

    @State private var draggedTaskId: String?
    @State private var dragMode: DragMode = .move
    @State private var dragDeltaX: CGFloat = 0

    private enum DragMode { case move, resizeEnd }
    private static let maxDays = 36_600

    private let rowHeight: CGFloat = WBSTableView.rowHeight

    /// Where days lie on the canvas. Worked out once for each drawing: it looks at all tasks.
    private struct TimeScale {
        let start: Int64
        let days: Int
        let pixelsPerDay: CGFloat

        var width: CGFloat { max(680, CGFloat(days) * pixelsPerDay) }
        func x(_ epoch: Int64) -> CGFloat { CGFloat(epoch - start) / 86_400.0 * pixelsPerDay }
    }

    private var timeScale: TimeScale {
        let minStart = vm.tasks.map(\.startDate).min() ?? vm.project.startDate
        let base = min(minStart, vm.project.startDate)
        let rem = base % 86_400
        let dayStart = base - (rem >= 0 ? rem : rem + 86_400)
        let start = dayStart - 3 * 86_400
        let maxEnd = vm.tasks.map(\.endDate).max() ?? (start + 45 * 86_400)
        let spanDays = Int((maxEnd - start) / 86_400) + 21
        return TimeScale(start: start, days: max(45, min(spanDays, Self.maxDays)), pixelsPerDay: vm.zoomLevel.pixelsPerDay)
    }

    var body: some View {
        let tasks = vm.visibleTasks
        let scale = timeScale
        let (timelineStart, totalDays, pixelsPerDay) = (scale.start, scale.days, scale.pixelsPerDay)
        let canvasHeight = max(320, CGFloat(tasks.count) * rowHeight + 40)
        let baseMap = Dictionary(uniqueKeysWithValues: vm.baselineTasks.map { ($0.taskId, $0) })
        let rowIndexById = Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0) })
        let isTracking = vm.activeView == .trackingGantt

        // The canvas is as tall as all rows together. Without a fixed viewport height it would
        // stretch the whole window content and push the ribbon and table header off screen.
        GeometryReader { viewport in
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 0) {
                GanttTimelineHeader(
                    timelineStart: timelineStart,
                    totalDays: totalDays,
                    pixelsPerDay: pixelsPerDay,
                    zoomLevel: vm.zoomLevel,
                    workCalendar: vm.activeCalendarCalculator,
                    firstWeekday: vm.formats.firstWeekday
                )
                .zIndex(2)

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, size in
                        // 1. Days off and holidays
                        let workCalendar = vm.activeCalendarCalculator
                        // Only these rows are on screen
                        let firstRow = min(tasks.count, max(0, Int(vm.syncedScrollY / rowHeight) - 1))
                        let onScreen = firstRow..<min(tasks.count, firstRow + Int(viewport.size.height / rowHeight) + 3)
                        for d in 0..<totalDays {
                            let dayEpoch = timelineStart + Int64(d) * 86_400
                            let shade: Color? = switch workCalendar.dayKind(onDayStart: dayEpoch) {
                            case .working: nil
                            case .dayOff: .secondary.opacity(0.10)
                            case .holiday: .orange.opacity(0.10)
                            case .partialHoliday: .orange.opacity(0.05)
                            }
                            if let shade {
                                let rect = CGRect(x: CGFloat(d) * pixelsPerDay, y: 0, width: pixelsPerDay, height: size.height)
                                ctx.fill(Path(rect), with: .color(shade))
                            }
                            if vm.zoomLevel == .day {
                                let x = CGFloat(d) * pixelsPerDay
                                ctx.stroke(
                                    Path { p in p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)) },
                                    with: .color(Color.secondary.opacity(0.10)),
                                    lineWidth: 0.5
                                )
                            }
                        }

                        // 2. Horizontal row dividers & selection highlight
                        for i in onScreen {
                            let t = tasks[i]
                            let y = CGFloat(i) * rowHeight
                            if vm.selectedTaskIds.contains(t.id) {
                                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: rowHeight)), with: .color(Color.accentColor.opacity(0.18)))
                            } else if vm.showsAsCritical(t) {
                                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: rowHeight)), with: .color(Color.red.opacity(0.10)))
                            }
                            ctx.stroke(
                                Path { p in p.move(to: CGPoint(x: 0, y: y + rowHeight)); p.addLine(to: CGPoint(x: size.width, y: y + rowHeight)) },
                                with: .color(Color.secondary.opacity(0.12)),
                                lineWidth: 0.5
                            )
                        }

                        // 3. Today Vertical Line
                        if vm.showTodayLine {
                            let todayX = scale.x(DashboardSummary.currentTime())
                            if todayX >= 0 && todayX <= size.width {
                                ctx.stroke(
                                    Path { p in p.move(to: CGPoint(x: todayX, y: 0)); p.addLine(to: CGPoint(x: todayX, y: size.height)) },
                                    with: .color(Color.red.opacity(0.65)),
                                    style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                                )
                                // The canvas moves up while scrolling; keep the label at the bottom of the visible part.
                                let visibleBottom = vm.syncedScrollY + viewport.size.height - GanttTimelineHeader.height
                                ctx.draw(
                                    Text(L("Bugün")).font(.system(size: 10, weight: .medium)).foregroundStyle(.red),
                                    at: CGPoint(x: todayX + 5, y: min(size.height, visibleBottom) - 22),
                                    anchor: .leading
                                )
                            }
                        }

                        // 4. Orthogonal Dependency Arrows
                        for dep in vm.dependencies {
                            guard let pRow = rowIndexById[dep.predecessorId],
                                  let sRow = rowIndexById[dep.successorId],
                                  max(pRow, sRow) >= onScreen.lowerBound, min(pRow, sRow) < onScreen.upperBound else { continue }
                            let pTask = tasks[pRow]
                            let sTask = tasks[sRow]
                            let startX = dep.type == .SS || dep.type == .SF ? scale.x(pTask.startDate) : scale.x(pTask.endDate)
                            let startY = CGFloat(pRow) * rowHeight + rowHeight * 0.5
                            let endX = dep.type == .FF || dep.type == .SF ? scale.x(sTask.endDate) : scale.x(sTask.startDate)
                            let endY = CGFloat(sRow) * rowHeight + rowHeight * 0.5
                            let strokeColor = Color.secondary.opacity(0.8)

                            var path = Path()
                            path.move(to: CGPoint(x: startX, y: startY))
                            let elbowX = startX + 8
                            path.addLine(to: CGPoint(x: elbowX, y: startY))
                            if endX >= elbowX {
                                path.addLine(to: CGPoint(x: elbowX, y: endY))
                                path.addLine(to: CGPoint(x: endX, y: endY))
                            } else {
                                let midY = startY + (endY > startY ? rowHeight * 0.5 : -rowHeight * 0.5)
                                path.addLine(to: CGPoint(x: elbowX, y: midY))
                                path.addLine(to: CGPoint(x: endX - 8, y: midY))
                                path.addLine(to: CGPoint(x: endX - 8, y: endY))
                                path.addLine(to: CGPoint(x: endX, y: endY))
                            }
                            ctx.stroke(path, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))

                            // Arrowhead
                            var head = Path()
                            head.move(to: CGPoint(x: endX, y: endY))
                            head.addLine(to: CGPoint(x: endX - 5, y: endY - 3))
                            head.addLine(to: CGPoint(x: endX - 5, y: endY + 3))
                            head.closeSubpath()
                            ctx.fill(head, with: .color(strokeColor))
                        }

                        // 5. Task Bars, Summary Brackets, Milestones, Slack & Baseline Bars
                        for i in onScreen {
                            let task = tasks[i]
                            let y = CGFloat(i) * rowHeight
                            let isDragging = draggedTaskId == task.id
                            var sx = scale.x(task.startDate)
                            var ex = scale.x(task.endDate)
                            if isDragging {
                                if dragMode == .move { sx += dragDeltaX; ex += dragDeltaX }
                                else { ex = max(sx + 6, ex + dragDeltaX) }
                            }
                            let barW = max(6, ex - sx)

                            // Baseline Bar (Tracking Gantt or Format toggle)
                            if (isTracking || vm.showBaselineBars), let bt = baseMap[task.id] {
                                let bsx = scale.x(bt.startDate)
                                let bex = scale.x(bt.endDate)
                                let baseRect = CGRect(x: bsx, y: y + rowHeight - 9, width: max(4, bex - bsx), height: 5)
                                ctx.fill(Path(roundedRect: baseRect, cornerRadius: 1.5), with: .color(Color.gray.opacity(0.65)))
                            }

                            // Slack Line
                            if vm.showSlackBars && task.taskType == .task && task.totalSlackMinutes > 0, let lf = task.lateFinish {
                                let lfX = scale.x(lf)
                                if lfX > ex + 2 {
                                    ctx.stroke(
                                        Path { p in p.move(to: CGPoint(x: ex, y: y + rowHeight * 0.5)); p.addLine(to: CGPoint(x: lfX, y: y + rowHeight * 0.5)) },
                                        with: .color(Color.teal.opacity(0.6)),
                                        style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])
                                    )
                                }
                            }

                            switch task.taskType {
                            case .summary:
                                let barRect = CGRect(x: sx, y: y + 10, width: barW, height: 7)
                                ctx.fill(Path(barRect), with: .color(Color.gray))
                                // Left & Right bracket tips
                                var leftTip = Path()
                                leftTip.move(to: CGPoint(x: sx, y: y + 17))
                                leftTip.addLine(to: CGPoint(x: sx + 6, y: y + 17))
                                leftTip.addLine(to: CGPoint(x: sx, y: y + 23))
                                leftTip.closeSubpath()
                                ctx.fill(leftTip, with: .color(Color.gray))

                                var rightTip = Path()
                                rightTip.move(to: CGPoint(x: ex, y: y + 17))
                                rightTip.addLine(to: CGPoint(x: ex - 6, y: y + 17))
                                rightTip.addLine(to: CGPoint(x: ex, y: y + 23))
                                rightTip.closeSubpath()
                                ctx.fill(rightTip, with: .color(Color.gray))

                            case .milestone:
                                let cy = y + rowHeight * 0.5
                                let r: CGFloat = 8
                                var diamond = Path()
                                diamond.move(to: CGPoint(x: sx, y: cy - r))
                                diamond.addLine(to: CGPoint(x: sx + r, y: cy))
                                diamond.addLine(to: CGPoint(x: sx, y: cy + r))
                                diamond.addLine(to: CGPoint(x: sx - r, y: cy))
                                diamond.closeSubpath()
                                ctx.fill(diamond, with: .color(Color.orange))

                            case .task:
                                // Leave room for the baseline bar below when there is one
                                let hasBaseline = (isTracking || vm.showBaselineBars) && baseMap[task.id] != nil
                                let barH: CGFloat = hasBaseline ? 15 : 18
                                let barY = y + (hasBaseline ? 5 : 7)
                                let barRect = CGRect(x: sx, y: barY, width: barW, height: barH)
                                let barColor = vm.showsAsCritical(task) ? Color.red : Color.accentColor
                                let bar = Path(roundedRect: barRect, cornerRadius: 4)

                                // Pale bar for the whole duration, solid part for the completed share
                                ctx.fill(bar, with: .color(barColor.opacity(0.38)))
                                if task.percentComplete > 0 {
                                    var done = ctx
                                    done.clip(to: bar)
                                    let progW = barW * CGFloat(task.percentComplete / 100.0)
                                    done.fill(Path(CGRect(x: sx, y: barY, width: progW, height: barH)), with: .color(barColor.opacity(0.9)))
                                }
                                ctx.stroke(
                                    Path(roundedRect: barRect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 3.5),
                                    with: .color(barColor),
                                    lineWidth: 1
                                )
                            }

                            // Variance label in Tracking Gantt
                            if isTracking, let v = vm.variances[task.id], v.finishVarianceMinutes != 0 {
                                let days = Double(v.finishVarianceMinutes) / Double(vm.project.minutesPerDay)
                                let sign = days > 0 ? "+" : ""
                                let txt = sign + DurationAndPredecessorParser.dayText(days)
                                ctx.draw(
                                    Text(txt).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(days > 0 ? .red : .green),
                                    at: CGPoint(x: ex + 6, y: y + rowHeight * 0.5),
                                    anchor: .leading
                                )
                            }
                        }
                    }
                    .frame(width: scale.width, height: max(canvasHeight, viewport.size.height - GanttTimelineHeader.height))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                if draggedTaskId == nil {
                                    let row = Int(value.startLocation.y / rowHeight)
                                    if row >= 0 && row < tasks.count && tasks[row].taskType != .summary {
                                        let t = tasks[row]
                                        draggedTaskId = t.id
                                        vm.selectedTaskId = t.id
                                        let ex = scale.x(t.endDate)
                                        dragMode = t.taskType == .task && abs(value.startLocation.x - ex) <= 10 ? .resizeEnd : .move
                                    }
                                }
                                dragDeltaX = value.translation.width
                            }
                            .onEnded { value in
                                defer { draggedTaskId = nil; dragDeltaX = 0 }
                                guard let tid = draggedTaskId, let t = tasks.first(where: { $0.id == tid }) else { return }
                                let deltaDays = Int((value.translation.width / pixelsPerDay).rounded())
                                guard deltaDays != 0 else { return }
                                if dragMode == .move {
                                    vm.moveTaskStartDate(id: tid, newStartEpoch: t.startDate + Int64(deltaDays) * 86_400)
                                } else {
                                    let newDur = max(60, t.durationMinutes + deltaDays * vm.project.minutesPerDay)
                                    vm.updateTaskDurationMinutes(id: tid, minutes: newDur)
                                }
                            }
                    )
                    .onTapGesture { loc in
                        let row = Int(loc.y / rowHeight)
                        if row >= 0 && row < tasks.count {
                            vm.selectedTaskId = tasks[row].id
                        }
                    }
                    .offset(y: -vm.syncedScrollY)
                }
                .clipped()
            }
            .frame(height: viewport.size.height, alignment: .top)
            .clipped()
        }
        .background(VerticalScrollCatcher { delta in
            let visibleRowsHeight = viewport.size.height - GanttTimelineHeader.height
            let maxOffset = max(0, CGFloat(tasks.count) * rowHeight - visibleRowsHeight)
            vm.syncedScrollY = min(maxOffset, max(0, vm.syncedScrollY - delta))
        })
        }
    }
}

/// The Gantt only scrolls horizontally by itself; this forwards vertical wheel/trackpad movement over it.
private struct VerticalScrollCatcher: NSViewRepresentable {
    let onScroll: (CGFloat) -> Void

    final class CatcherView: NSView {
        var onScroll: ((CGFloat) -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, event.window === self.window,
                      self.bounds.contains(self.convert(event.locationInWindow, from: nil)),
                      abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) else { return event }
                // A mouse wheel reports lines, a trackpad reports points.
                let factor: CGFloat = event.hasPreciseScrollingDeltas ? 1 : WBSTableView.rowHeight
                self.onScroll?(event.scrollingDeltaY * factor)
                return nil
            }
        }
    }

    func makeNSView(context: Context) -> CatcherView {
        let view = CatcherView()
        view.onScroll = onScroll
        return view
    }

    func updateNSView(_ view: CatcherView, context: Context) { view.onScroll = onScroll }
}
