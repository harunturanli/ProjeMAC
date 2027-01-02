import Foundation

/// Public holidays of many countries, read from `Holidays.json`. Only confirmed dates are in it: the file is made by
/// `scripts/generate_holidays.py`, and nothing is calculated here.
public struct HolidayCatalog: Sendable {
    public struct Holiday: Identifiable, Equatable, Sendable {
        public let id: String
        /// In the app's language where it is known, otherwise in English
        public let name: String
        /// As the country writes it, when that is different
        public let nativeName: String?
        /// UTC day starts
        public let firstDay: Int64
        public let lastDay: Int64
        /// Work ends at this minute on a half day
        public let workUntil: Int?
        /// A day of the weekend that is worked in place of another one
        public let isWorkingDay: Bool
    }

    private struct File: Decodable {
        struct Country: Decodable {
            /// Date as 20270131, index of the name, number of days and, for half days, the minute work ends
            let h: [[Int]]
            /// Years with holidays whose dates are not confirmed
            let u: [Int]?
            /// Working days in place of others
            let w: [Int]?
        }
        let version: Int
        let generated: String
        let firstYear: Int
        let lastYear: Int
        /// English, Turkish, German, French, native
        let names: [[String]]
        let countries: [String: Country]
    }

    private let file: File

    /// Day the data was put together, "2027-01-02"
    public var generated: String { file.generated }
    public var years: ClosedRange<Int> { file.firstYear...file.lastYear }
    public var countries: [String] { file.countries.keys.sorted() }

    /// Throws for anything that is not a complete file of this kind, because it can come from the network.
    public init(data: Data) throws {
        let file: File
        do { file = try JSONDecoder().decode(File.self, from: data) } catch {
            throw UserError(L("Tatil verileri okunamadı."), detail: "holidays: \(error)")
        }
        func isDate(_ n: Int) -> Bool {
            (1900...2200).contains(n / 10_000) && (1...12).contains(n / 100 % 100) && (1...31).contains(n % 100)
        }
        let isValid = file.version == 1 && file.firstYear <= file.lastYear && file.firstYear >= 1900 && file.lastYear <= 2200 && !file.countries.isEmpty
            && file.generated.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
            && file.names.allSatisfy { $0.count == 5 && !$0[0].isEmpty }
            && file.countries.allSatisfy { code, country in
                code.count == 2 && (country.w ?? []).allSatisfy(isDate) && country.h.allSatisfy { row in
                    (3...4).contains(row.count) && isDate(row[0]) && file.names.indices.contains(row[1]) && (1...60).contains(row[2])
                        && (row.count == 3 || (1..<1440).contains(row[3]))
                }
            }
        guard isValid else { throw UserError(L("Tatil verileri okunamadı."), detail: "holidays: invalid content") }
        self.file = file
    }

    public func holidays(in code: String, years: ClosedRange<Int>) -> [Holiday] {
        guard let country = file.countries[code] else { return [] }
        let days = country.h.map { row -> Holiday in
            let first = Self.epoch(row[0])
            let names = file.names[row[1]]
            return Holiday(
                id: "\(row[0])-\(row[1])-\(row.count)", name: Self.name(names), nativeName: names[4].isEmpty ? nil : names[4],
                firstDay: first, lastDay: first + Int64(row[2] - 1) * 86_400, workUntil: row.count == 4 ? row[3] : nil, isWorkingDay: false
            )
        }
        let replacements = (country.w ?? []).map { date in
            Holiday(
                id: "\(date)-w", name: L("Telafi Çalışma Günü"), nativeName: nil, firstDay: Self.epoch(date), lastDay: Self.epoch(date),
                workUntil: nil, isWorkingDay: true
            )
        }
        return (days + replacements)
            .filter { years.contains(DateText.year(of: $0.firstDay)) || years.contains(DateText.year(of: $0.lastDay)) }
            .sorted { ($0.firstDay, $0.name) < ($1.firstDay, $1.name) }
    }

    /// The law of the country has no days off at the moment; that is not the same as missing data.
    public func hasNoDaysOff(in code: String) -> Bool { file.countries[code]?.h.isEmpty == true }

    /// Years in which the country has holidays that are missing here because nobody has confirmed their dates.
    public func unconfirmedYears(in code: String, years: ClosedRange<Int>) -> [Int] {
        (file.countries[code]?.u ?? []).filter(years.contains)
    }

    private static func name(_ names: [String]) -> String {
        let own: String
        switch AppLanguage.current {
        case .english: own = names[0]
        case .turkish: own = names[1]
        case .german: own = names[2]
        case .french: own = names[3]
        }
        if !own.isEmpty { return own }
        // The Turkish holidays are in the app's own table as well
        let translated = L(key: names[1])
        return translated.isEmpty || translated == names[1] ? names[0] : translated
    }

    private static func epoch(_ date: Int) -> Int64 {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let day = calendar.date(from: DateComponents(year: date / 10_000, month: date / 100 % 100, day: date % 100))
        return Int64(day?.timeIntervalSince1970 ?? 0)
    }

    /// The same for several holidays, which can fall on one day: such a day gets one entry, and a full day off goes
    /// before a half day or a working day.
    public static func missing(_ holidays: [Holiday], in existing: [CalendarException], calendarId: String) -> [CalendarException] {
        func isFull(_ holiday: Holiday) -> Bool { holiday.workUntil == nil && !holiday.isWorkingDay }
        var result: [CalendarException] = []
        for holiday in holidays.filter(isFull) + holidays.filter({ !isFull($0) }) {
            result += missing(holiday, in: existing + result, calendarId: calendarId)
        }
        return result.sorted { $0.startDate < $1.startDate }
    }

    /// What has to be added for a holiday: only the days that have no entry yet. So nothing is added twice, in
    /// whatever language it was added first, and the user's own days keep their meaning.
    public static func missing(_ holiday: Holiday, in existing: [CalendarException], calendarId: String) -> [CalendarException] {
        let free = stride(from: holiday.firstDay, through: holiday.lastDay, by: 86_400).filter { day in
            !existing.contains { $0.startDate < day + 86_400 && $0.endDate >= day }
        }
        var result: [CalendarException] = []
        for day in free {
            if let last = result.last, last.endDate + 1 == day {
                result[result.count - 1].endDate = day + 86_399
            } else {
                var new = CalendarException(
                    calendarId: calendarId, name: holiday.name, startDate: day, endDate: day + 86_399, isWorking: holiday.isWorkingDay
                )
                new.intervals = holiday.workUntil.map { [WorkingInterval(startMinute: 0, endMinute: $0)] }
                result.append(new)
            }
        }
        return result
    }
}
