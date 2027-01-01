import Foundation

public struct SpreadsheetColumnMapping: Sendable, Equatable {
    public var nameColumn: Int
    public var durationColumn: Int?
    public var wbsColumn: Int?
    public var predecessorsColumn: Int?
    public var percentColumn: Int?
    public var fixedCostColumn: Int?
    public var startColumn: Int?
    public var modeColumn: Int?
    public var constraintColumn: Int?
    public var constraintDateColumn: Int?

    public init(
        nameColumn: Int = 0,
        durationColumn: Int? = 1,
        wbsColumn: Int? = nil,
        predecessorsColumn: Int? = nil,
        percentColumn: Int? = nil,
        fixedCostColumn: Int? = nil,
        startColumn: Int? = nil,
        modeColumn: Int? = nil,
        constraintColumn: Int? = nil,
        constraintDateColumn: Int? = nil
    ) {
        self.nameColumn = nameColumn
        self.durationColumn = durationColumn
        self.wbsColumn = wbsColumn
        self.predecessorsColumn = predecessorsColumn
        self.percentColumn = percentColumn
        self.fixedCostColumn = fixedCostColumn
        self.startColumn = startColumn
        self.modeColumn = modeColumn
        self.constraintColumn = constraintColumn
        self.constraintDateColumn = constraintDateColumn
    }
}

public enum SpreadsheetIO {
    /// Reads UTF-8 and UTF-16 as well as the Turkish Windows encoding older versions of Excel write.
    public static func decode(_ data: Data) -> String? {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) { return String(data: data, encoding: .utf16) }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1254)
    }

    /// Finds the columns by their header names. Returns nil when there is no task name column.
    public static func detectMapping(inCSV csvText: String) -> SpreadsheetColumnMapping? {
        guard let header = parseCSV(csvText).first else { return nil }
        let titles = header.map(SearchText.normalize)
        // `key` is a title this app exports, in any language; the others come from other programs
        func column(_ key: String, _ others: String...) -> Int? {
            let wanted = (LocalizedText.allLanguages(key) + others).map(SearchText.normalize)
            return titles.firstIndex { wanted.contains($0) }
        }

        guard let name = column("Görev Adı", "görev", "ad", "name", "task", "vorgang", "aufgabe", "tâche", "nom") else { return nil }
        return SpreadsheetColumnMapping(
            nameColumn: name,
            durationColumn: column("Süre"),
            wbsColumn: column("WBS"),
            predecessorsColumn: column("Öncüller", "öncül"),
            percentColumn: column("% Tamamlanma", "tamamlanma"),
            fixedCostColumn: column("Sabit Maliyet"),
            startColumn: column("Başlangıç"),
            modeColumn: column("Planlama"),
            constraintColumn: column("Kısıt", "constraint type"),
            constraintDateColumn: column("Kısıt Tarihi")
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
        // A quote that is never closed is an ordinary character; reading goes back to where it stands.
        var opening: (index: Int, rowCount: Int, row: [String], field: String)?
        var literalQuote: Int?

        while i < chars.count || inQuotes {
            if i >= chars.count {
                guard let start = opening else { break }
                rows.removeLast(rows.count - start.rowCount)
                currentRow = start.row
                field = start.field
                inQuotes = false
                literalQuote = start.index
                i = start.index
            }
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
                // Only at the beginning of a cell; `5" pipe` contains an inch sign
                if c == "\"", i != literalQuote, field.allSatisfy({ $0 == " " }) {
                    inQuotes = true
                    opening = (i, rows.count, currentRow, field)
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

    /// `problems` names every cell that could not be used, so that nothing is replaced silently. Manually
    /// scheduled tasks start at midnight of their day; the caller knows the working hours.
    public static func importTasks(
        fromCSV csvText: String,
        projectId: String,
        projectStart: Int64,
        hoursPerDay: Double = 8,
        hasHeader: Bool = true,
        mapping: SpreadsheetColumnMapping
    ) -> (tasks: [TaskItem], dependencies: [TaskDependency], problems: [String]) {
        let rows = parseCSV(csvText)
        let dataRows = hasHeader ? Array(rows.dropFirst()) : rows

        var tasks: [TaskItem] = []
        var predStrings: [String] = []
        var problems: [String] = []
        let dateTime = exportDateFormatter("yyyy-MM-dd HH:mm")

        for (idx, row) in dataRows.enumerated() {
            guard mapping.nameColumn < row.count else { continue }
            let name = plainText(row[mapping.nameColumn])
            guard !name.isEmpty else { continue }

            func cell(_ column: Int?) -> String { column.flatMap { $0 < row.count ? row[$0] : nil } ?? "" }
            func problem(_ text: String) { problems.append(L("\(tasks.count + 1). görev (\(name)): \(text)")) }

            let durText = cell(mapping.durationColumn)
            let parsedDuration = DurationAndPredecessorParser.parseDurationMinutes(durText, hoursPerDay: hoursPerDay).flatMap { $0 < 0 ? nil : $0 }
            if parsedDuration == nil && !durText.isEmpty { problem(L("süre anlaşılamadı, 1 gün yazıldı: \(durText)")) }
            let durMin = parsedDuration ?? Project.minutesPerDay(hours: hoursPerDay)

            let wbs = mapping.wbsColumn.flatMap { $0 < row.count ? plainText(row[$0]) : nil } ?? "\(idx + 1)"
            let level = min(max(0, wbs.split(separator: ".").count - 1), ImportLimits.maxOutlineLevel)

            let pctText = cell(mapping.percentColumn)
            let pct = NumberText.parse(pctText)
            if pct == nil && !pctText.isEmpty { problem(L("yüzde anlaşılamadı: \(pctText)")) }

            let costText = cell(mapping.fixedCostColumn)
            let cost = NumberText.parse(costText)
            if cost == nil && !costText.isEmpty { problem(L("sabit maliyet anlaşılamadı: \(costText)")) }

            let constraintText = cell(mapping.constraintColumn)
            let constraintDateText = cell(mapping.constraintDateColumn)
            var constraint = ConstraintType(rawValue: constraintText.uppercased()) ?? .ASAP
            let constraintDate = dateTime.date(from: constraintDateText).map { Int64($0.timeIntervalSince1970) }
                ?? DateText.parse(constraintDateText, defaultYear: 2000)
            if !constraintText.isEmpty && ConstraintType(rawValue: constraintText.uppercased()) == nil {
                problem(L("kısıt anlaşılamadı: \(constraintText)"))
            } else if constraint != .ASAP && constraint != .ALAP && constraintDate == nil {
                problem(L("kısıt tarihi anlaşılamadı: \(constraintDateText)"))
                constraint = .ASAP
            }

            let isManual = LocalizedText.allLanguages("Manuel").map(SearchText.normalize).contains(SearchText.normalize(cell(mapping.modeColumn)))
            let startText = cell(mapping.startColumn)
            let manualStart = isManual
                ? dateTime.date(from: startText + " 00:00").map { Int64($0.timeIntervalSince1970) } ?? DateText.parse(startText, defaultYear: 2000)
                : nil
            if isManual && manualStart == nil { problem(L("başlangıç anlaşılamadı: \(startText)")) }

            predStrings.append(cell(mapping.predecessorsColumn))

            tasks.append(
                TaskItem(
                    projectId: projectId,
                    outlineLevel: level,
                    wbsCode: wbs,
                    sortOrder: tasks.count,
                    name: name,
                    taskType: durMin == 0 ? .milestone : .task,
                    schedulingMode: manualStart == nil ? .auto : .manual,
                    durationMinutes: durMin,
                    startDate: manualStart ?? projectStart,
                    endDate: manualStart ?? projectStart,
                    constraintType: constraint,
                    constraintDate: constraint == .ASAP || constraint == .ALAP ? nil : constraintDate,
                    percentComplete: min(100, max(0, pct ?? 0)),
                    fixedCost: max(0, cost ?? 0)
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
            func problem(_ text: String) { problems.append(L("\(i + 1). görev (\(tasks[i].name)): \(text)")) }
            let parsed = DurationAndPredecessorParser.parsePredecessors(predStr, hoursPerDay: hoursPerDay)
            if DurationAndPredecessorParser.parsePredecessorsStrictly(predStr, hoursPerDay: hoursPerDay) == nil {
                problem(L("öncül anlaşılamadı: \(predStr)"))
            }
            for item in parsed {
                let pIdx = item.rowNumber - 1
                guard pIdx >= 0 && pIdx < tasks.count && pIdx != i else {
                    problem(L("öncül satırı kullanılamıyor: \(item.rowNumber)"))
                    continue
                }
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

        return (tasks, deps, problems)
    }

    /// Excel and others calculate text that begins like this, whoever wrote it.
    private static func beginsLikeFormula(_ text: String) -> Bool {
        text.unicodeScalars.first { $0 != "'" }.map { "=+-@\t\r\n".unicodeScalars.contains($0) } ?? false
    }

    /// With an apostrophe in front it stays text; `plainText` takes that away again.
    static func guardedText(_ text: String) -> String { beginsLikeFormula(text) ? "'" + text : text }
    static func plainText(_ text: String) -> String { text.hasPrefix("'") && beginsLikeFormula(text) ? String(text.dropFirst()) : text }

    private static func exportDateFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = format
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }

    /// Exports tasks to UTF-8 BOM CSV, which Excel opens with all letters intact. Excel expects semicolons where
    /// decimals are written with a comma, and commas elsewhere.
    public static func exportCSV(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        includesCosts: Bool = true,
        formats: RegionalFormat = RegionalFormat()
    ) -> Data {
        let df = exportDateFormatter("yyyy-MM-dd")
        let dateTime = exportDateFormatter("yyyy-MM-dd HH:mm")
        let rowMap = Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0 + 1) })

        let delimiter = formats.decimalSeparator == "," ? ";" : ","
        func csvCell(_ raw: String) -> String {
            if raw.contains(delimiter) || raw.contains("\"") || raw.unicodeScalars.contains(where: { $0 == "\n" || $0 == "\r" }) {
                return "\"\(raw.replacingOccurrences(of: "\"", with: "\"\""))\""
            }
            return raw
        }

        var titles = [
            "ID", L("WBS"), L("Görev Adı"), L("Tür"), L("Süre"), L("Başlangıç"), L("Bitiş"), L("Öncüller"), L("% Tamamlanma")
        ]
        if includesCosts {
            titles += [L("Maliyet (\(project.currencyCode))"), L("Sabit Maliyet"), L("Planlama"), L("Kısıt"), L("Kısıt Tarihi")]
        }
        var lines = [titles.map(csvCell).joined(separator: delimiter)]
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
            // The customer's file has neither costs nor the limits the plan was made with
            let isPlain = t.constraintType == .ASAP || t.constraintType == .ALAP
            let internals = includesCosts ? [
                String(format: "%.2f", t.fixedCost + t.calculatedCost), String(format: "%.2f", t.fixedCost),
                t.schedulingMode == .manual ? L("Manuel") : "",
                t.constraintType == .ASAP ? "" : t.constraintType.rawValue,
                isPlain ? "" : t.constraintDate.map { dateTime.string(from: Date(timeIntervalSince1970: TimeInterval($0))) } ?? ""
            ] : []
            lines.append(([
                "\(idx + 1)",
                csvCell(guardedText(t.wbsCode)),
                csvCell(guardedText(t.name)),
                t.taskType.rawValue,
                dur,
                start,
                end,
                csvCell(preds),
                csvCell("\(formats.number(t.percentComplete))%")
            ] + internals).joined(separator: delimiter))
        }

        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(Data(lines.joined(separator: "\r\n").utf8))
        return data
    }
}
