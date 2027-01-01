import Foundation

public struct SpreadsheetColumnMapping: Sendable, Equatable {
    public var nameColumn: Int
    public var durationColumn: Int?
    public var wbsColumn: Int?
    public var predecessorsColumn: Int?
    public var percentColumn: Int?
    public var fixedCostColumn: Int?

    public init(
        nameColumn: Int = 0,
        durationColumn: Int? = 1,
        wbsColumn: Int? = nil,
        predecessorsColumn: Int? = nil,
        percentColumn: Int? = nil,
        fixedCostColumn: Int? = nil
    ) {
        self.nameColumn = nameColumn
        self.durationColumn = durationColumn
        self.wbsColumn = wbsColumn
        self.predecessorsColumn = predecessorsColumn
        self.percentColumn = percentColumn
        self.fixedCostColumn = fixedCostColumn
    }
}

public enum SpreadsheetIO {
    /// Finds the columns by their header names. Returns nil when there is no task name column.
    public static func detectMapping(inCSV csvText: String) -> SpreadsheetColumnMapping? {
        guard let header = parseCSV(csvText).first else { return nil }
        let titles = header.map(SearchText.normalize)
        func column(_ names: String...) -> Int? {
            let wanted = names.map(SearchText.normalize)
            return titles.firstIndex { wanted.contains($0) }
        }

        guard let name = column("görev adı", "görev", "ad", "name", "task name", "task") else { return nil }
        return SpreadsheetColumnMapping(
            nameColumn: name,
            durationColumn: column("süre", "duration"),
            wbsColumn: column("wbs"),
            predecessorsColumn: column("öncüller", "öncül", "predecessors"),
            percentColumn: column("% tamamlanma", "tamamlanma", "% complete"),
            fixedCostColumn: column("sabit maliyet", "fixed cost")
        )
    }

    /// RFC 4180 compliant CSV parser supporting quoted fields and `;` or `,` delimiters.
    public static func parseCSV(_ text: String) -> [[String]] {
        let withoutBOM = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let cleaned = withoutBOM.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let firstLine = cleaned.split(separator: "\n", maxSplits: 1).first.map(String.init) ?? ""
        let delimiter: Character = firstLine.filter({ $0 == ";" }).count > firstLine.filter({ $0 == "," }).count ? ";" : ","

        var rows: [[String]] = []
        var currentRow: [String] = []
        var field = ""
        var inQuotes = false
        let chars = Array(cleaned)
        var i = 0

        while i < chars.count {
            let c = chars[i]
            if inQuotes {
                if c == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        field.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(c)
                }
            } else {
                if c == "\"" {
                    inQuotes = true
                } else if c == delimiter {
                    currentRow.append(field.trimmingCharacters(in: .whitespaces))
                    field = ""
                } else if c == "\n" {
                    currentRow.append(field.trimmingCharacters(in: .whitespaces))
                    if currentRow.contains(where: { !$0.isEmpty }) {
                        rows.append(currentRow)
                    }
                    currentRow = []
                    field = ""
                } else {
                    field.append(c)
                }
            }
            i += 1
        }

        if !field.isEmpty || !currentRow.isEmpty {
            currentRow.append(field.trimmingCharacters(in: .whitespaces))
            if currentRow.contains(where: { !$0.isEmpty }) {
                rows.append(currentRow)
            }
        }
        return rows
    }

    public static func importTasks(
        fromCSV csvText: String,
        projectId: String,
        projectStart: Int64,
        hoursPerDay: Double = 8,
        hasHeader: Bool = true,
        mapping: SpreadsheetColumnMapping
    ) -> (tasks: [TaskItem], dependencies: [TaskDependency]) {
        let rows = parseCSV(csvText)
        let dataRows = hasHeader ? Array(rows.dropFirst()) : rows

        var tasks: [TaskItem] = []
        var predStrings: [String] = []

        for (idx, row) in dataRows.enumerated() {
            guard mapping.nameColumn < row.count else { continue }
            let name = row[mapping.nameColumn]
            guard !name.isEmpty else { continue }

            let durText = mapping.durationColumn.flatMap { $0 < row.count ? row[$0] : nil } ?? "1g"
            let durMin = DurationAndPredecessorParser.parseDurationMinutes(durText, hoursPerDay: hoursPerDay) ?? Int((hoursPerDay * 60).rounded())

            let wbs = mapping.wbsColumn.flatMap { $0 < row.count ? row[$0] : nil } ?? "\(idx + 1)"
            let level = max(0, wbs.split(separator: ".").count - 1)

            let pctText = mapping.percentColumn.flatMap { $0 < row.count ? row[$0] : nil } ?? "0"
            let pct = Double(pctText.replacingOccurrences(of: "%", with: "").replacingOccurrences(of: ",", with: ".")) ?? 0

            let costText = mapping.fixedCostColumn.flatMap { $0 < row.count ? row[$0] : nil } ?? "0"
            let cost = NumberText.parse(costText) ?? 0

            let predText = mapping.predecessorsColumn.flatMap { $0 < row.count ? row[$0] : nil } ?? ""
            predStrings.append(predText)

            tasks.append(
                TaskItem(
                    projectId: projectId,
                    outlineLevel: level,
                    wbsCode: wbs,
                    sortOrder: tasks.count,
                    name: name,
                    taskType: durMin == 0 ? .milestone : .task,
                    durationMinutes: max(0, durMin),
                    startDate: projectStart,
                    endDate: projectStart,
                    percentComplete: min(100, max(0, pct)),
                    fixedCost: max(0, cost)
                )
            )
        }

        // Resolve parentIds from outlineLevel
        var parentStack: [(level: Int, id: String)] = []
        for i in tasks.indices {
            while let last = parentStack.last, last.level >= tasks[i].outlineLevel {
                parentStack.removeLast()
            }
            tasks[i].parentId = parentStack.last?.id
            parentStack.append((tasks[i].outlineLevel, tasks[i].id))
        }

        // Resolve dependencies
        var deps: [TaskDependency] = []
        for (i, predStr) in predStrings.enumerated() where i < tasks.count && !predStr.isEmpty {
            let parsed = DurationAndPredecessorParser.parsePredecessors(predStr, hoursPerDay: hoursPerDay)
            for item in parsed {
                let pIdx = item.rowNumber - 1
                guard pIdx >= 0 && pIdx < tasks.count && pIdx != i else { continue }
                deps.append(
                    TaskDependency(
                        projectId: projectId,
                        predecessorId: tasks[pIdx].id,
                        successorId: tasks[i].id,
                        type: item.type,
                        lagMinutes: item.lagMinutes
                    )
                )
            }
        }

        return (tasks, deps)
    }

    /// Exports tasks to UTF-8 BOM CSV (opens cleanly in Excel with Turkish characters).
    public static func exportCSV(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        includesCosts: Bool = true
    ) -> Data {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.timeZone = TimeZone(secondsFromGMT: 0)
        let rowMap = Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0 + 1) })

        func csvCell(_ raw: String) -> String {
            if raw.contains(";") || raw.contains("\"") || raw.contains("\n") {
                return "\"\(raw.replacingOccurrences(of: "\"", with: "\"\""))\""
            }
            return raw
        }

        var lines: [String] = ["ID;WBS;Görev Adı;Tür;Süre;Başlangıç;Bitiş;Öncüller;% Tamamlanma"
            + (includesCosts ? ";Maliyet (\(project.currencyCode));Sabit Maliyet" : "")]
        for (idx, t) in tasks.enumerated() {
            let dur = DurationAndPredecessorParser.formatDuration(t.durationMinutes, hoursPerDay: project.hoursPerDay)
            let start = df.string(from: Date(timeIntervalSince1970: TimeInterval(t.startDate)))
            let end = df.string(from: Date(timeIntervalSince1970: TimeInterval(t.endDate)))
            let preds = DurationAndPredecessorParser.formatPredecessors(
                for: t.id,
                dependencies: dependencies,
                rowNumberByTaskId: rowMap,
                hoursPerDay: project.hoursPerDay
            )
            let costs = includesCosts ? [String(format: "%.2f", t.fixedCost + t.calculatedCost), String(format: "%.2f", t.fixedCost)] : []
            lines.append(([
                "\(idx + 1)",
                csvCell(t.wbsCode),
                csvCell(t.name),
                t.taskType.rawValue,
                dur,
                start,
                end,
                csvCell(preds),
                "\(Int(t.percentComplete))%"
            ] + costs).joined(separator: ";"))
        }

        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(Data(lines.joined(separator: "\r\n").utf8))
        return data
    }
}
