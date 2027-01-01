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
    /// About 48 years of eight-hour days; keeps the calendar within the range it can count.
    public static let maxMinutes = 6_000_000

    /// Parses MS Project style duration strings into working minutes (1g = 480 dk, 1s/1h = 60 dk, 1w = 2400 dk).
    /// Understands the units of every language, whichever is in use: Turkish ("5g", "4s", "2hf", "30dk"), English
    /// ("5d", "4h", "2w", "30m"), German ("5T", "4Std", "2W", "30Min") and French ("5j", "4h", "2sem", "30min").
    /// Returns nil for text it does not know and for durations beyond `maxMinutes`.
    public static func parseDurationMinutes(_ input: String, hoursPerDay: Double = 8) -> Int? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }

        let pattern = #"^([+-]?\d+(?:[.,]\d+)?)\s*(\p{L}+)?\.?$"#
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

        let minutesPerDay = (hoursPerDay * 60).rounded()
        let minutes: Double
        switch unit {
        case "dk", "dakika", "m", "min", "mins", "minute", "minutes", "minuten":
            minutes = value
        case "s", "sa", "saat", "h", "hr", "hrs", "hour", "hours", "std", "stunde", "stunden", "heure", "heures":
            minutes = value * 60.0
        case "hf", "hafta", "w", "wk", "week", "weeks", "woche", "wochen", "sem", "semaine", "semaines":
            minutes = value * minutesPerDay * 5.0
        case "g", "gün", "gun", "d", "day", "days", "t", "tag", "tage", "j", "jour", "jours":
            minutes = value * minutesPerDay
        default:
            return nil
        }
        // Converting a number that is too large for Int would end the app
        guard abs(minutes) <= Double(maxMinutes) else { return nil }
        return Int(minutes.rounded())
    }

    /// The short units durations are written with; `parseDurationMinutes` reads them back in any language.
    public static var units: (day: String, hour: String, minute: String) {
        switch AppLanguage.current {
        case .turkish: return ("g", "s", "dk")
        case .english: return ("d", "h", "min")
        case .german: return ("T", "h", "min")
        case .french: return ("j", "h", "min")
        }
    }

    /// "1.5g", "1,5T"
    public static func dayText(_ days: Double) -> String {
        let text = String(format: "%.1f", days) + units.day
        switch AppLanguage.current {
        case .turkish, .english: return text
        case .german, .french: return text.replacingOccurrences(of: ".", with: ",")
        }
    }

    public static func formatDuration(_ minutes: Int, hoursPerDay: Double = 8) -> String {
        let minPerDay = max(1, Int((hoursPerDay * 60).rounded()))
        let units = units
        if minutes == 0 { return "0\(units.day)" }
        if minutes % minPerDay == 0 {
            return "\(minutes / minPerDay)\(units.day)"
        }
        if minutes * 2 % minPerDay == 0 {
            return dayText(Double(minutes) / Double(minPerDay))
        }
        if minutes % 60 == 0 {
            return "\(minutes / 60)\(units.hour)"
        }
        return "\(minutes)\(units.minute)"
    }

    /// Parses MS Project predecessor syntax: e.g. "3", "3SS+2g", "4FF-1g", "2, 5FS+4s"
    public static func parsePredecessors(_ input: String, hoursPerDay: Double = 8) -> [ParsedPredecessor] {
        let tokens = input.split(whereSeparator: { $0 == "," || $0 == ";" })
        let pattern = #"^\s*(\d+)\s*(FS|SS|FF|SF)?\s*([+-]\s*\d+(?:[.,]\d+)?\s*\p{L}*\.?)?\s*$"#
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
    public static func parsePredecessorsStrictly(_ input: String, hoursPerDay: Double = 8) -> [ParsedPredecessor]? {
        let tokens = input.split(whereSeparator: { $0 == "," || $0 == ";" })
            .filter { !$0.allSatisfy(\.isWhitespace) }
        let parsed = parsePredecessors(input, hoursPerDay: hoursPerDay)
        return parsed.count == tokens.count ? parsed : nil
    }

    public static func formatPredecessors(
        for taskId: String,
        dependencies: [TaskDependency],
        rowNumberByTaskId: [String: Int],
        hoursPerDay: Double = 8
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
            // A comma would separate two predecessors
            return "\(row)\(typePart)\(lagPart.replacingOccurrences(of: ",", with: "."))"
        }.joined(separator: ", ")
    }
}
