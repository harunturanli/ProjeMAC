import Foundation

/// Dates as typed in the table, as UTC day starts.
public enum DateText {
    /// Accepts 5.1.2027, 05.01.27, 5/1/2027, 2027-01-05, and 5.1 (in `defaultYear`).
    public static func parse(_ text: String, defaultYear: Int) -> Int64? {
        let fields = text.trimmingCharacters(in: .whitespaces)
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

    public static func format(_ epoch: Int64) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "dd.MM.yyyy"
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f.string(from: Date(timeIntervalSince1970: TimeInterval(epoch)))
    }

    public static func isSameDay(_ a: Int64, _ b: Int64) -> Bool { a / 86_400 == b / 86_400 }
}
