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

        for sIdx in summaryIndices {
            let sid = result[sIdx].id
            guard let childIndices = childrenByParent[sid], !childIndices.isEmpty else { continue }
            result[sIdx].taskType = .summary

            var minStart = Int64.max
            var maxEnd = Int64.min
            var totalDurationWeight = 0.0
            var completedWeight = 0.0
            var totalChildCost = 0.0
            var totalChildActualCost = 0.0
            var anyCritical = false

            for cIdx in childIndices {
                let c = result[cIdx]
                if c.startDate < minStart { minStart = c.startDate }
                if c.endDate > maxEnd { maxEnd = c.endDate }
                let dur = Double(max(0, c.durationMinutes))
                totalDurationWeight += dur
                completedWeight += dur * c.percentComplete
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
            if totalDurationWeight > 0 {
                result[sIdx].percentComplete = (completedWeight / totalDurationWeight).rounded()
            } else {
                let avg = childIndices.reduce(0.0) { $0 + result[$1].percentComplete } / Double(childIndices.count)
                result[sIdx].percentComplete = avg.rounded()
            }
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
