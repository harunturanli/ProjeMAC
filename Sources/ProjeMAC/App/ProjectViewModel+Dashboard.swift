import ProjeMACCore

extension ProjectViewModel {
    /// The dashboard has a tab of its own in the ribbon and is shown as long as that is selected.
    var showsDashboard: Bool { selectedRibbonTab == .dashboard }

    func dashboardSummary(now: Int64) -> DashboardSummary? {
        DashboardSummary(
            project: project, tasks: tasks, resources: resources, assignments: assignments,
            baselineTasks: baselineTasks, calendar: activeCalendarCalculator, now: now
        )
    }

    /// Selects a task in the Gantt view, even if it is collapsed or filtered out.
    func showTask(_ id: String) {
        reveal(id)
        if !visibleTasks.contains(where: { $0.id == id }) { filterMode = .all }
        selectedTaskId = id
        activeView = .gantt
    }
}
