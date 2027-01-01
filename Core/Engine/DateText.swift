import Foundation

/// Dates as typed in the table, as UTC day starts.
public enum DateText {
    /// Accepts 5.1.2027, 05.01.27, 5/1/2027, 2027-01-05, and 5.1 (in `defaultYear`), with the day
    /// before the month unless `isMonthFirst`. English writes the month as a word, which is understood in every language: 5 Jan 2027.
    public static func parse(_ text: String, defaultYear: Int, isMonthFirst: Bool = false) -> Int64? {
        let text = text.trimmingCharacters(in: .whitespaces)
        let inNumbers = withMonthAsNumber(text)
        let fields = inNumbers
            .split(omittingEmptySubsequences: false) { ".,/-".contains($0) }
        var parts = fields.map { Int($0) }
        if parts.count == 3, fields[2].isEmpty { parts.removeLast() } // "5.1."
        guard parts.count == 2 || parts.count == 3, parts.allSatisfy({ ($0 ?? 0) > 0 }) else { return nil }
        var numbers = parts.compactMap { $0 }
        if numbers.count == 2 {
            numbers.append(defaultYear)
        }
        if fields[0].count == 4 {
            numbers.reverse()
        } else if isMonthFirst, inNumbers == text {
            numbers.swapAt(0, 1)
        }
        if numbers[2] < 100 { numbers[2] += 2000 }
        guard (1900...2200).contains(numbers[2]) else { return nil }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let wanted = DateComponents(year: numbers[2], month: numbers[1], day: numbers[0])
        guard let date = calendar.date(from: wanted) else { return nil }
        // 31.02 would silently become a day in March
        let actual = calendar.dateComponents([.year, .month, .day], from: date)
        guard actual.month == wanted.month, actual.day == wanted.day else { return nil }
        return Int64(date.timeIntervalSince1970)
    }

    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    /// "5 Jan 2027" and "5 January" as "5.1.2027" and "5.1"; other texts stay as they are.
    private static func withMonthAsNumber(_ text: String) -> String {
        let parts = text.lowercased().split { " .,/-".contains($0) }
        guard parts.count == 2 || parts.count == 3, parts[1].count >= 3,
              let month = months.firstIndex(of: String(parts[1].prefix(3))) else { return text }
        return ([parts[0], "\(month + 1)"] + parts.dropFirst(2)).joined(separator: ".")
    }

    /// The word for the month keeps English dates clear for readers who expect the month first.
    static func pattern(_ language: AppLanguage) -> String {
        switch language {
        case .turkish, .german: return "dd.MM.yyyy"
        case .english: return "dd MMM yyyy"
        case .french: return "dd/MM/yyyy"
        }
    }

    /// Formatters may be used from several threads as long as nobody changes them.
    private final class Formatters: @unchecked Sendable {
        private let lock = NSLock()
        private var known: [String: DateFormatter] = [:]
        func formatter(_ pattern: String) -> DateFormatter {
            lock.withLock {
                if let formatter = known[pattern] { return formatter }
                let new = DateFormatter()
                new.locale = Locale(identifier: "en_US_POSIX")
                new.timeZone = TimeZone(secondsFromGMT: 0)
                new.dateFormat = pattern
                known[pattern] = new
                return new
            }
        }
    }

    private static let formatters = Formatters()

    static func format(_ epoch: Int64, pattern: String) -> String {
        formatters.formatter(pattern).string(from: Date(timeIntervalSince1970: TimeInterval(epoch)))
    }

    /// As the app's language writes it; a project uses its own `RegionalFormat`.
    public static func format(_ epoch: Int64) -> String { format(epoch, pattern: pattern(.current)) }

    /// With a year of two digits, for narrow columns.
    public static func formatShort(_ epoch: Int64) -> String { RegionalFormat().shortDate(epoch) }

    public static func year(of epoch: Int64) -> Int { Int(format(epoch, pattern: "yyyy")) ?? 2000 }

    public static func isSameDay(_ a: Int64, _ b: Int64) -> Bool { a / 86_400 == b / 86_400 }
}
