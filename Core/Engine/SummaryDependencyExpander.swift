import Foundation

/// The CPM passes only work on leaf tasks. This turns links from or to a summary task into equivalent
/// links on the leaf tasks below it. Expanded links keep the id of the original link.
enum SummaryDependencyExpander {
    static func expand(
        tasks: [TaskItem],
        dependencies: [TaskDependency]
    ) -> (dependencies: [TaskDependency], violations: [ScheduleViolation]) {
        var children: [String: [String]] = [:]
        var taskById: [String: TaskItem] = [:]
        for task in tasks {
            taskById[task.id] = task
            if let parentId = task.parentId { children[parentId, default: []].append(task.id) }
        }

        func isSummary(_ id: String) -> Bool {
            children[id] != nil || taskById[id]?.taskType == .summary
        }
        func leaves(of id: String) -> [String] {
            guard isSummary(id) else { return [id] }
            return (children[id] ?? []).flatMap(leaves)
        }

        var expanded: [TaskDependency] = []
        expanded.reserveCapacity(dependencies.count)
        var violations: [ScheduleViolation] = []

        for dep in dependencies {
            guard let pred = taskById[dep.predecessorId], let succ = taskById[dep.successorId] else { continue }
            let predIsSummary = isSummary(pred.id)
            let succIsSummary = isSummary(succ.id)
            guard predIsSummary || succIsSummary else {
                expanded.append(dep)
                continue
            }

            // A summary finishes with its last subtask, so FS/FF from it equal the same link from every leaf.
            // Its start is the earliest subtask start, so FS/SS into it equal the same link into every leaf.
            let typeIsExpressible = (!predIsSummary || dep.type == .FS || dep.type == .FF)
                && (!succIsSummary || dep.type == .FS || dep.type == .SS)
            let predLeaves = leaves(of: pred.id)
            let succLeaves = leaves(of: succ.id)
            let overlaps = !Set(predLeaves).isDisjoint(with: succLeaves)

            guard typeIsExpressible, !overlaps, !predLeaves.isEmpty, !succLeaves.isEmpty else {
                violations.append(
                    ScheduleViolation(
                        kind: .unsupportedDependency,
                        message: L("Özet görev bağı uygulanamıyor: \(pred.name) → \(succ.name) (\(dep.type.rawValue))."),
                        taskIds: [pred.id, succ.id],
                        dependencyIds: [dep.id],
                        resolutions: [
                            ViolationResolution(title: L("Bağı kaldır"), actionType: "remove_dependency", targetId: dep.id)
                        ]
                    )
                )
                continue
            }
            for p in predLeaves {
                for s in succLeaves {
                    var link = dep
                    link.predecessorId = p
                    link.successorId = s
                    expanded.append(link)
                }
            }
        }
        return (expanded, violations)
    }
}
