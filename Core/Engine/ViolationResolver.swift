import Foundation

public enum ViolationKind: String, Sendable, Equatable {
    case circularDependency
    case constraintConflict
    case unsupportedDependency
}

public struct ViolationResolution: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let actionType: String // "remove_dependency" | "relax_constraint"
    public let targetId: String

    public init(id: String = UUID().uuidString, title: String, actionType: String, targetId: String) {
        self.id = id
        self.title = title
        self.actionType = actionType
        self.targetId = targetId
    }
}

public struct ScheduleViolation: Identifiable, Sendable, Equatable {
    public let id: String
    public let kind: ViolationKind
    public let message: String
    public let taskIds: [String]
    public let dependencyIds: [String]
    public let resolutions: [ViolationResolution]

    public init(
        id: String = UUID().uuidString,
        kind: ViolationKind,
        message: String,
        taskIds: [String],
        dependencyIds: [String] = [],
        resolutions: [ViolationResolution] = []
    ) {
        self.id = id
        self.kind = kind
        self.message = message
        self.taskIds = taskIds
        self.dependencyIds = dependencyIds
        self.resolutions = resolutions
    }
}

public enum ViolationResolver {
    /// Detects circular dependencies using DFS and returns exact cycle chains + one-click removal suggestions.
    public static func detectCycles(tasks: [TaskItem], dependencies: [TaskDependency]) -> [ScheduleViolation] {
        let taskMap = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0) })
        var adj: [String: [TaskDependency]] = [:]
        for dep in dependencies {
            adj[dep.predecessorId, default: []].append(dep)
        }

        // 0 = unvisited, 1 = visiting, 2 = visited
        var state: [String: Int] = [:]
        var pathTasks: [String] = []
        var pathDeps: [TaskDependency] = []
        var violations: [ScheduleViolation] = []
        var reportedEdgeSets: Set<Set<String>> = []

        func dfs(_ u: String) {
            state[u] = 1
            pathTasks.append(u)

            for dep in adj[u] ?? [] {
                let v = dep.successorId
                if state[v] == 1 {
                    // Cycle found! Slice from v in pathTasks
                    if let startIdx = pathTasks.firstIndex(of: v) {
                        let cycleTasks = Array(pathTasks[startIdx...])
                        let cycleDeps = Array(pathDeps[startIdx...]) + [dep]
                        let edgeSet = Set(cycleDeps.map(\.id))
                        if !reportedEdgeSets.contains(edgeSet) {
                            reportedEdgeSets.insert(edgeSet)
                            let names = cycleTasks.map { taskMap[$0]?.name ?? $0 }.joined(separator: " → ")
                            let resolutions = cycleDeps.map { d in
                                let pName = taskMap[d.predecessorId]?.name ?? d.predecessorId
                                let sName = taskMap[d.successorId]?.name ?? d.successorId
                                return ViolationResolution(
                                    title: "Bağı kaldır: \(pName) → \(sName)",
                                    actionType: "remove_dependency",
                                    targetId: d.id
                                )
                            }
                            violations.append(
                                ScheduleViolation(
                                    kind: .circularDependency,
                                    message: "Döngüsel bağımlılık tespit edildi: \(names) → \(taskMap[v]?.name ?? v)",
                                    taskIds: cycleTasks,
                                    dependencyIds: cycleDeps.map(\.id),
                                    resolutions: resolutions
                                )
                            )
                        }
                    }
                } else if state[v] == nil {
                    pathDeps.append(dep)
                    dfs(v)
                    pathDeps.removeLast()
                }
            }

            pathTasks.removeLast()
            state[u] = 2
        }

        for task in tasks where state[task.id] == nil {
            dfs(task.id)
        }
        return violations
    }

    /// Detects impossible date constraint conflicts against predecessor-driven dates.
    public static func detectConstraintConflict(
        task: TaskItem,
        predecessorDrivenStart: Int64,
        predecessorDrivenFinish: Int64
    ) -> ScheduleViolation? {
        guard let cDate = task.constraintDate else { return nil }
        switch task.constraintType {
        case .MSO where predecessorDrivenStart > cDate:
            return ScheduleViolation(
                kind: .constraintConflict,
                message: "'\(task.name)' görevinin MSO kısıtı, öncül görevlerin zorladığı başlangıç tarihinden önce.",
                taskIds: [task.id],
                resolutions: [
                    ViolationResolution(title: "Kısıtı ASAP olarak gevşet", actionType: "relax_constraint", targetId: task.id)
                ]
            )
        case .SNLT where predecessorDrivenStart > cDate:
            return ScheduleViolation(
                kind: .constraintConflict,
                message: "'\(task.name)' görevinin SNLT (En Geç Başlangıç) kısıtı aşıldı.",
                taskIds: [task.id],
                resolutions: [
                    ViolationResolution(title: "Kısıtı ASAP olarak gevşet", actionType: "relax_constraint", targetId: task.id)
                ]
            )
        case .MFO where predecessorDrivenFinish > cDate:
            return ScheduleViolation(
                kind: .constraintConflict,
                message: "'\(task.name)' görevinin MFO kısıtı, öncül görevlerin zorladığı bitiş tarihinden önce.",
                taskIds: [task.id],
                resolutions: [
                    ViolationResolution(title: "Kısıtı ASAP olarak gevşet", actionType: "relax_constraint", targetId: task.id)
                ]
            )
        case .FNLT where predecessorDrivenFinish > cDate:
            return ScheduleViolation(
                kind: .constraintConflict,
                message: "'\(task.name)' görevinin FNLT (En Geç Bitiş) kısıtı aşıldı.",
                taskIds: [task.id],
                resolutions: [
                    ViolationResolution(title: "Kısıtı ASAP olarak gevşet", actionType: "relax_constraint", targetId: task.id)
                ]
            )
        default:
            return nil
        }
    }
}
