import Foundation

extension ProjectViewModel {
    /// The tab whose commands open the screen that is visible now. The resource sheet is in two tabs.
    var screenTab: RibbonTab {
        if showsDashboard { return .dashboard }
        switch activeView {
        case .gantt, .trackingGantt: return .view
        case .resourceSheet: return selectedRibbonTab == .view ? .view : .resource
        }
    }

    var screenTitle: String { showsDashboard ? RibbonTab.dashboard.title : activeView.title }
}

/// Which tab and screen each project was last seen with. Kept in the preferences, since looking around must not change
/// the project file.
@MainActor
enum NavigationMemory {
    static let key = "navigation"
    private static let limit = 50

    /// Oldest first: project, tab, view
    private static func entries(_ defaults: UserDefaults) -> [[String]] {
        (defaults.array(forKey: key) as? [[String]] ?? []).filter { $0.count == 3 }
    }

    static func save(_ vm: ProjectViewModel, in defaults: UserDefaults = .standard) {
        let entry = [vm.project.id, vm.selectedRibbonTab.rawValue, vm.activeView.rawValue]
        let old = entries(defaults)
        guard old.last != entry else { return }
        defaults.set(Array((old.filter { $0[0] != entry[0] } + [entry]).suffix(limit)), forKey: key)
    }

    static func restore(_ vm: ProjectViewModel, from defaults: UserDefaults = .standard) {
        guard let entry = entries(defaults).last(where: { $0[0] == vm.project.id }),
              let tab = RibbonTab(rawValue: entry[1]), let view = ActiveWorkspaceView(rawValue: entry[2]) else { return }
        // The view first: asking for one leaves the dashboard
        if vm.activeView != view { vm.activeView = view }
        if vm.selectedRibbonTab != tab { vm.selectedRibbonTab = tab }
    }
}
