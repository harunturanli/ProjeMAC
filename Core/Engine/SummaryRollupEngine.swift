import Foundation

public enum SummaryRollupEngine {
    /// Rolls up startDate, endDate, durationMinutes, duration-weighted percentComplete, and costs
    /// from leaf tasks upward to summary tasks, and ensures WBS codes are sequential.
    public static func rollup(tasks: [TaskItem], calendar: CalendarCalculator) -> [TaskItem] {
        var result = tasks
        var indexById: [String: Int] = [:]
        var childrenByParent: [String: [Int]] = [:]

        for (i, t) in result.enumerated() {
            indexById[t.id] = i
            if let pid = t.parentId {
                childrenByParent[pid, default: []].append(i)
            }
        }

        // Process summary tasks from deepest outlineLevel up to 0
        let summaryIndices = result.indices
            .filter { childrenByParent[result[$0].id]?.isEmpty == false || result[$0].taskType == .summary }
            .sorted { result[$0].outlineLevel > result[$1].outlineLevel }

        // Working minutes of the leaf tasks below a summary, and how many of them are done. A summary's own
        // duration says little about the work in it, because its subtasks can overlap.
        struct Progress { var total = 0.0; var done = 0.0; var isFinished = true }
        var progress: [Int: Progress] = [:]

        for sIdx in summaryIndices {
            let sid = result[sIdx].id
            guard let childIndices = childrenByParent[sid], !childIndices.isEmpty else { continue }
            result[sIdx].taskType = .summary

            var minStart = Int64.max
            var maxEnd = Int64.min
            var sum = Progress()
            var totalChildCost = 0.0
            var totalChildActualCost = 0.0
            var anyCritical = false

            for cIdx in childIndices {
                let c = result[cIdx]
                if c.startDate < minStart { minStart = c.startDate }
                if c.endDate > maxEnd { maxEnd = c.endDate }
                if let below = progress[cIdx] {
                    sum.total += below.total
                    sum.done += below.done
                    sum.isFinished = sum.isFinished && below.isFinished
                } else if c.taskType != .summary {
                    let dur = Double(max(0, c.durationMinutes))
                    sum.total += dur
                    sum.done += dur * c.percentComplete
                    sum.isFinished = sum.isFinished && c.percentComplete >= 100
                }
                totalChildCost += c.fixedCost + c.calculatedCost
                totalChildActualCost += c.actualCost
                if c.isCritical { anyCritical = true }
            }

            if minStart != Int64.max && maxEnd != Int64.min {
                result[sIdx].startDate = minStart
                result[sIdx].endDate = maxEnd
                result[sIdx].earlyStart = minStart
                result[sIdx].earlyFinish = maxEnd
                result[sIdx].durationMinutes = max(0, calendar.workingMinutesBetween(start: minStart, end: maxEnd))
            }
            progress[sIdx] = sum
            let average = sum.total > 0
                ? sum.done / sum.total
                : childIndices.reduce(0.0) { $0 + result[$1].percentComplete } / Double(childIndices.count)
            // Rounding must not call it finished while something is open
            result[sIdx].percentComplete = sum.isFinished ? average.rounded() : min(99, average.rounded())
            result[sIdx].calculatedCost = totalChildCost
            result[sIdx].actualCost = totalChildActualCost
            result[sIdx].isCritical = anyCritical
        }

        return recomputeWBSCodes(tasks: result)
    }

    /// Recomputes hierarchical WBS codes ("1", "1.1", "1.1.1", "2") based on `outlineLevel` order.
    public static func recomputeWBSCodes(tasks: [TaskItem]) -> [TaskItem] {
        var result = tasks
        var counters: [Int] = []

        for i in result.indices {
            let level = max(0, result[i].outlineLevel)
            if counters.count <= level {
                while counters.count <= level {
                    counters.append(0)
                }
            } else if counters.count > level + 1 {
                counters.removeLast(counters.count - (level + 1))
            }
            counters[level] += 1
            result[i].wbsCode = counters.map(String.init).joined(separator: ".")
            result[i].sortOrder = i
        }
        return result
    }
}
