import Foundation

/// Dates as typed in the table, as UTC day starts.
public enum DateText {
    /// Accepts 5.1.2027, 05.01.27, 5/1/2027, 2027-01-05, and 5.1 (in `defaultYear`), always with the
    /// day before the month. English writes the month as a word, which is understood in every language: 5 Jan 2027.
    public static func parse(_ text: String, defaultYear: Int) -> Int64? {
        let fields = withMonthAsNumber(text.trimmingCharacters(in: .whitespaces))
            .split(omittingEmptySubsequences: false) { ".,/-".contains($0) }
        var parts = fields.map { Int($0) }
        if parts.count == 3, fields[2].isEmpty { parts.removeLast() } // "5.1."
        guard parts.count == 2 || parts.count == 3, parts.allSatisfy({ ($0 ?? 0) > 0 }) else { return nil }
        var numbers = parts.compactMap { $0 }
        if numbers.count == 2 {
            numbers.append(defaultYear)
        } else if fields[0].count == 4 {
            numbers.reverse()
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
    private static func formatters(short: Bool) -> [AppLanguage: DateFormatter] {
        let year = short ? "yy" : "yyyy"
        return Dictionary(uniqueKeysWithValues: AppLanguage.allCases.map { language in
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(secondsFromGMT: 0)
            switch language {
            case .turkish, .german: f.dateFormat = "dd.MM.\(year)"
            case .english: f.dateFormat = "dd MMM \(year)"
            case .french: f.dateFormat = "dd/MM/\(year)"
            }
            return (language, f)
        })
    }

    // Formatters may be used from several threads as long as nobody changes them
    private static let long = formatters(short: false)
    private static let short = formatters(short: true)

    public static func format(_ epoch: Int64) -> String {
        long[.current]?.string(from: Date(timeIntervalSince1970: TimeInterval(epoch))) ?? ""
    }

    /// With a year of two digits, for narrow columns.
    public static func formatShort(_ epoch: Int64) -> String {
        short[.current]?.string(from: Date(timeIntervalSince1970: TimeInterval(epoch))) ?? ""
    }

    public static func isSameDay(_ a: Int64, _ b: Int64) -> Bool { a / 86_400 == b / 86_400 }
}
