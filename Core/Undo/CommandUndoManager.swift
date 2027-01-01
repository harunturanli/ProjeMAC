import Foundation

public struct ProjectSnapshot: Sendable, Equatable {
    public let tasks: [TaskItem]
    public let dependencies: [TaskDependency]
    public let resources: [ResourceItem]
    public let assignments: [ResourceAssignment]
    public let project: Project?
    public let calendars: [WorkCalendar]?
    public let calendarExceptions: [CalendarException]?
    public let resourceLeaves: [CalendarException]?
    /// Nil when the snapshot says nothing about the baseline
    public let baselineTasks: [BaselineTask]?
    public let baseline: Baseline?
    public let logos: ProjectLogos?
    public let region: RegionalSettings?
    public let label: String

    public init(
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        resources: [ResourceItem] = [],
        assignments: [ResourceAssignment] = [],
        project: Project? = nil,
        calendars: [WorkCalendar]? = nil,
        calendarExceptions: [CalendarException]? = nil,
        resourceLeaves: [CalendarException]? = nil,
        baseline: Baseline? = nil,
        baselineTasks: [BaselineTask]? = nil,
        logos: ProjectLogos? = nil,
        region: RegionalSettings? = nil,
        label: String
    ) {
        self.tasks = tasks
        self.dependencies = dependencies
        self.resources = resources
        self.assignments = assignments
        self.project = project
        self.calendars = calendars
        self.calendarExceptions = calendarExceptions
        self.resourceLeaves = resourceLeaves
        self.baseline = baseline
        self.baselineTasks = baselineTasks
        self.logos = logos
        self.region = region
        self.label = label
    }
}

@MainActor
public final class CommandUndoManager: ObservableObject {
    @Published public private(set) var canUndo: Bool = false
    @Published public private(set) var canRedo: Bool = false

    private var undoStack: [ProjectSnapshot] = []
    private var redoStack: [ProjectSnapshot] = []
    private let maxDepth: Int

    public init(maxDepth: Int = 60) {
        self.maxDepth = maxDepth
    }

    public func pushUndo(snapshot: ProjectSnapshot) {
        undoStack.append(snapshot)
        if undoStack.count > maxDepth {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
        syncFlags()
    }

    public func undo(current: ProjectSnapshot) -> ProjectSnapshot? {
        guard let prev = undoStack.popLast() else { return nil }
        redoStack.append(current)
        syncFlags()
        return prev
    }

    public func redo(current: ProjectSnapshot) -> ProjectSnapshot? {
        guard let next = redoStack.popLast() else { return nil }
        undoStack.append(current)
        syncFlags()
        return next
    }

    public func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
        syncFlags()
    }

    private func syncFlags() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }
}
