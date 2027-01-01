import Foundation

public struct ParsedPredecessor: Equatable, Sendable {
    public let rowNumber: Int // 1-based task row index
    public let type: DependencyType
    public let lagMinutes: Int

    public init(rowNumber: Int, type: DependencyType, lagMinutes: Int) {
        self.rowNumber = rowNumber
        self.type = type
        self.lagMinutes = lagMinutes
    }
}

public enum DurationAndPredecessorParser {
    /// Parses MS Project style duration strings into working minutes (1g = 480 dk, 1s/1h = 60 dk, 1w = 2400 dk).
    /// Supports Turkish ("5g", "4s", "2hf", "30dk", "0g") and English ("5d", "4h", "2w", "30m").
    public static func parseDurationMinutes(_ input: String, hoursPerDay: Int = 8) -> Int? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }

        let pattern = #"^([+-]?\d+(?:[.,]\d+)?)\s*(dk|m|min|s|sa|h|hr|g|gün|gun|d|day|hf|w|wk|week)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let numRange = Range(match.range(at: 1), in: trimmed) else {
            return nil
        }

        let numStr = String(trimmed[numRange]).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(numStr) else { return nil }

        let unit: String
        if let uRange = Range(match.range(at: 2), in: trimmed) {
            unit = String(trimmed[uRange])
        } else {
            unit = "g" // default unit = days
        }

        let minutesPerDay = Double(hoursPerDay * 60)
        switch unit {
        case "dk", "m", "min":
            return Int(value.rounded())
        case "s", "sa", "h", "hr":
            return Int((value * 60.0).rounded())
        case "hf", "w", "wk", "week":
            return Int((value * minutesPerDay * 5.0).rounded())
        default: // "g", "gün", "gun", "d", "day"
            return Int((value * minutesPerDay).rounded())
        }
    }

    public static func formatDuration(_ minutes: Int, hoursPerDay: Int = 8) -> String {
        let minPerDay = hoursPerDay * 60
        if minutes == 0 { return "0g" }
        if minutes % minPerDay == 0 {
            return "\(minutes / minPerDay)g"
        }
        if minutes % 60 == 0 {
            let days = Double(minutes) / Double(minPerDay)
            if abs(days - (days * 2).rounded() / 2) < 0.01 && minutes >= minPerDay / 2 {
                return String(format: "%.1fg", days)
            }
            return "\(minutes / 60)s"
        }
        return "\(minutes)dk"
    }

    /// Parses MS Project predecessor syntax: e.g. "3", "3SS+2g", "4FF-1g", "2, 5FS+4s"
    public static func parsePredecessors(_ input: String, hoursPerDay: Int = 8) -> [ParsedPredecessor] {
        let tokens = input.split(whereSeparator: { $0 == "," || $0 == ";" })
        let pattern = #"^\s*(\d+)\s*(FS|SS|FF|SF)?\s*([+-]\s*\d+(?:[.,]\d+)?\s*[a-zA-ZğüşöçıĞÜŞÖÇİ]*)?\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }

        var out: [ParsedPredecessor] = []
        for rawToken in tokens {
            let token = String(rawToken).trimmingCharacters(in: .whitespaces)
            guard !token.isEmpty,
                  let match = regex.firstMatch(in: token, range: NSRange(token.startIndex..., in: token)),
                  let idRange = Range(match.range(at: 1), in: token),
                  let rowNum = Int(token[idRange]), rowNum >= 1 else { continue }

            let depType: DependencyType
            if let tRange = Range(match.range(at: 2), in: token),
               let parsed = DependencyType(rawValue: token[tRange].uppercased()) {
                depType = parsed
            } else {
                depType = .FS
            }

            var lag = 0
            if let lRange = Range(match.range(at: 3), in: token) {
                let lagText = String(token[lRange]).replacingOccurrences(of: " ", with: "")
                guard let parsedLag = parseDurationMinutes(lagText, hoursPerDay: hoursPerDay) else { continue }
                lag = parsedLag
            }
            out.append(ParsedPredecessor(rowNumber: rowNum, type: depType, lagMinutes: lag))
        }
        return out
    }

    /// Like `parsePredecessors`, but returns nil when any part of the text cannot be understood.
    public static func parsePredecessorsStrictly(_ input: String, hoursPerDay: Int = 8) -> [ParsedPredecessor]? {
        let tokens = input.split(whereSeparator: { $0 == "," || $0 == ";" })
            .filter { !$0.allSatisfy(\.isWhitespace) }
        let parsed = parsePredecessors(input, hoursPerDay: hoursPerDay)
        return parsed.count == tokens.count ? parsed : nil
    }

    public static func formatPredecessors(
        for taskId: String,
        dependencies: [TaskDependency],
        rowNumberByTaskId: [String: Int],
        hoursPerDay: Int = 8
    ) -> String {
        let incoming = dependencies.filter { $0.successorId == taskId }
        return incoming.compactMap { dep -> String? in
            guard let row = rowNumberByTaskId[dep.predecessorId] else { return nil }
            let typePart = (dep.type == .FS && dep.lagMinutes == 0) ? "" : dep.type.rawValue
            let lagPart: String
            if dep.lagMinutes > 0 {
                lagPart = "+\(formatDuration(dep.lagMinutes, hoursPerDay: hoursPerDay))"
            } else if dep.lagMinutes < 0 {
                lagPart = "-\(formatDuration(-dep.lagMinutes, hoursPerDay: hoursPerDay))"
            } else {
                lagPart = ""
            }
            return "\(row)\(typePart)\(lagPart)"
        }.joined(separator: ", ")
    }
}
