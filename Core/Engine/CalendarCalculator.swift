import Foundation

public struct CalendarCalculator: Sendable {
    public typealias Interval = (start: Int, end: Int)

    public enum DayKind: Sendable { case working, dayOff, holiday, partialHoliday }

    /// Monday to Sunday, in minutes since midnight
    private let week: [[Interval]]
    /// The usual hours, for an extra working day on a weekend
    public let typicalDay: [Interval]
    /// Special days by number of days since 1970
    private let special: [Int64: (intervals: [Interval], kind: DayKind)]
    /// How many days to look through before giving up: a century, or ten years in a calendar without working days
    private let dayLimit: Int

    public init(workingWeek: WorkingWeek = .standard, exceptions: [CalendarException] = []) {
        func minutes(_ day: [WorkingInterval]) -> [Interval] { day.compactMap(\.minutes).sorted { $0.start < $1.start } }
        let week = workingWeek.days.map(minutes)
        let typical = minutes(workingWeek.typicalDay)

        // An extra working day wins over a holiday, a full holiday over a partial one
        struct Found { var extra: [Interval]?; var isFree = false; var limits: [[Interval]] = [] }
        var found: [Int64: Found] = [:]
        for ex in exceptions where ex.endDate >= ex.startDate {
            let first = Self.dayNumber(ex.startDate)
            let hours = ex.intervals.map(minutes)
            for day in first...min(Self.dayNumber(ex.endDate), first + 3660) {
                if ex.isWorking {
                    let usual = week[Self.weekday(day)]
                    found[day, default: Found()].extra = hours ?? (usual.isEmpty ? typical : usual)
                } else if let hours {
                    found[day, default: Found()].limits.append(hours)
                } else {
                    found[day, default: Found()].isFree = true
                }
            }
        }
        var special: [Int64: (intervals: [Interval], kind: DayKind)] = [:]
        for (day, f) in found {
            if let extra = f.extra {
                special[day] = (extra, .working)
            } else if f.isFree {
                special[day] = ([], .holiday)
            } else {
                let usual = week[Self.weekday(day)]
                let rest = f.limits.reduce(usual) { hours, limit in
                    hours.flatMap { h in
                        limit.compactMap { l in
                            let s = max(h.start, l.start), e = min(h.end, l.end)
                            return e > s ? (s, e) : nil
                        }
                    }
                }
                special[day] = (rest, usual.isEmpty ? .dayOff : rest.isEmpty ? .holiday : .partialHoliday)
            }
        }
        self.week = week
        dayLimit = week.allSatisfy(\.isEmpty) ? 3_660 : 36_600
        self.typicalDay = typical
        self.special = special
    }

    private static func dayNumber(_ epoch: Int64) -> Int64 {
        epoch >= 0 ? epoch / 86_400 : (epoch - 86_399) / 86_400
    }

    /// 0 = Monday; day 0 (1970-01-01) was a Thursday
    private static func weekday(_ day: Int64) -> Int { Int(((day + 3) % 7 + 7) % 7) }

    /// Working intervals of the day in minutes since midnight.
    public func workingIntervals(onDayStart dayStartEpoch: Int64) -> [Interval] {
        let day = Self.dayNumber(dayStartEpoch)
        return special[day]?.intervals ?? week[Self.weekday(day)]
    }

    /// What remains of a day's hours when work stops at the given minute.
    static func hours(_ hours: [Interval], until end: Int) -> [Interval] {
        hours.filter { $0.start < end }.map { (start: $0.start, end: min($0.end, end)) }
    }

    public func dayKind(onDayStart dayStartEpoch: Int64) -> DayKind {
        let day = Self.dayNumber(dayStartEpoch)
        return special[day]?.kind ?? (week[Self.weekday(day)].isEmpty ? .dayOff : .working)
    }

    private func startOfUTCDay(_ epoch: Int64) -> Int64 {
        let rem = epoch % 86_400
        return rem >= 0 ? (epoch - rem) : (epoch - rem - 86_400)
    }

    /// Snaps `epoch` forward to the earliest valid working instant (inclusive).
    public func nextWorkingStart(from epoch: Int64) -> Int64 {
        var dayStart = startOfUTCDay(epoch)
        var minuteOfDay = Int((epoch - dayStart) / 60)

        for _ in 0..<3660 {
            let intervals = workingIntervals(onDayStart: dayStart)
            for iv in intervals {
                if minuteOfDay <= iv.start {
                    return dayStart + Int64(iv.start * 60)
                }
                if minuteOfDay < iv.end {
                    return dayStart + Int64(minuteOfDay * 60)
                }
            }
            dayStart += 86_400
            minuteOfDay = 0
        }
        return epoch
    }

    /// Snaps `epoch` backward to the latest valid working end instant (inclusive).
    public func previousWorkingEnd(from epoch: Int64) -> Int64 {
        var dayStart = startOfUTCDay(epoch)
        var minuteOfDay = Int((epoch - dayStart) / 60)

        for _ in 0..<3660 {
            let intervals = workingIntervals(onDayStart: dayStart)
            for iv in intervals.reversed() {
                if minuteOfDay >= iv.end {
                    return dayStart + Int64(iv.end * 60)
                }
                if minuteOfDay > iv.start {
                    return dayStart + Int64(minuteOfDay * 60)
                }
            }
            dayStart -= 86_400
            minuteOfDay = 1440
        }
        return epoch
    }

    /// Where something without duration takes place: at `epoch` if that is working time or the very end
    /// of it, otherwise at the next working start.
    public func milestoneTime(from epoch: Int64) -> Int64 {
        previousWorkingEnd(from: epoch) == epoch ? epoch : nextWorkingStart(from: epoch)
    }

    /// Adds positive or negative working minutes to `epoch`.
    public func addWorkingMinutes(_ minutes: Int, to epoch: Int64) -> Int64 {
        if minutes == 0 {
            return epoch
        }
        if minutes > 0 {
            var remaining = minutes
            var cursor = nextWorkingStart(from: epoch)
            var dayStart = startOfUTCDay(cursor)
            var minuteOfDay = Int((cursor - dayStart) / 60)

            for _ in 0..<dayLimit {
                let intervals = workingIntervals(onDayStart: dayStart)
                for iv in intervals {
                    let effStart = max(minuteOfDay, iv.start)
                    if effStart < iv.end {
                        let avail = iv.end - effStart
                        if remaining <= avail {
                            return dayStart + Int64((effStart + remaining) * 60)
                        }
                        remaining -= avail
                        minuteOfDay = iv.end
                    }
                }
                dayStart += 86_400
                minuteOfDay = 0
                cursor = dayStart
            }
            return cursor
        } else {
            var remaining = -minutes
            var cursor = previousWorkingEnd(from: epoch)
            var dayStart = startOfUTCDay(cursor)
            var minuteOfDay = Int((cursor - dayStart) / 60)

            for _ in 0..<dayLimit {
                let intervals = workingIntervals(onDayStart: dayStart)
                for iv in intervals.reversed() {
                    let effEnd = min(minuteOfDay, iv.end)
                    if effEnd > iv.start {
                        let avail = effEnd - iv.start
                        if remaining <= avail {
                            return dayStart + Int64((effEnd - remaining) * 60)
                        }
                        remaining -= avail
                        minuteOfDay = iv.start
                    }
                }
                dayStart -= 86_400
                minuteOfDay = 1440
                cursor = dayStart + 86_400
            }
            return cursor
        }
    }

    /// Computes signed working minutes between `start` and `end`.
    public func workingMinutesBetween(start: Int64, end: Int64) -> Int {
        if start == end { return 0 }
        if end < start {
            return -workingMinutesBetween(start: end, end: start)
        }

        var total = 0
        var dayStart = startOfUTCDay(start)
        let endDayStart = startOfUTCDay(end)
        var guardDays = 0

        while dayStart <= endDayStart && guardDays < dayLimit {
            let intervals = workingIntervals(onDayStart: dayStart)
            let rangeStartMin = (dayStart == startOfUTCDay(start)) ? Int((start - dayStart) / 60) : 0
            let rangeEndMin = (dayStart == endDayStart) ? Int((end - dayStart) / 60) : 1440

            for iv in intervals {
                let s = max(iv.start, rangeStartMin)
                let e = min(iv.end, rangeEndMin)
                if e > s {
                    total += (e - s)
                }
            }
            dayStart += 86_400
            guardDays += 1
        }
        return total
    }

    /// Builds Turkey official & religious holidays for a given calendarId from JSON data.
    public static func loadTurkeyHolidays(from jsonData: Data, calendarId: String, years: ClosedRange<Int> = 2025...2035) throws -> [CalendarException] {
        struct FixedHoliday: Decodable { let month: Int; let day: Int; let name: String; let workUntil: String? }
        struct ReligiousHoliday: Decodable { let name: String; let start: String; let end: String }
        struct Payload: Decodable { let fixedHolidays: [FixedHoliday]; let religiousHolidays: [ReligiousHoliday]; let eveWorkUntil: String }

        let payload = try JSONDecoder().decode(Payload.self, from: jsonData)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.timeZone = TimeZone(secondsFromGMT: 0)

        var out: [CalendarException] = []
        for year in years {
            for fh in payload.fixedHolidays {
                var comps = DateComponents()
                comps.year = year; comps.month = fh.month; comps.day = fh.day
                if let d = cal.date(from: comps) {
                    let s = Int64(d.timeIntervalSince1970)
                    var holiday = CalendarException(calendarId: calendarId, name: "\(L(key: fh.name)) (\(year))", startDate: s, endDate: s + 86_399)
                    holiday.intervals = fh.workUntil.map { [WorkingInterval(start: "00:00", end: $0)] }
                    out.append(holiday)
                }
            }
        }
        for rh in payload.religiousHolidays {
            if let sd = df.date(from: rh.start), let ed = df.date(from: rh.end) {
                let s = Int64(sd.timeIntervalSince1970)
                let e = Int64(ed.timeIntervalSince1970) + 86_399
                // "Ramazan Bayramı 2027": only the name is translated
                let title = rh.name.prefix { !$0.isNumber }.trimmingCharacters(in: .whitespaces)
                let name = L(key: title) + rh.name.dropFirst(title.count)
                var eve = CalendarException(calendarId: calendarId, name: L("\(name) Arifesi"), startDate: s - 86_400, endDate: s - 1)
                eve.intervals = [WorkingInterval(start: "00:00", end: payload.eveWorkUntil)]
                out.append(eve)
                out.append(CalendarException(calendarId: calendarId, name: name, startDate: s, endDate: e, isWorking: false))
            }
        }
        return out
    }
}
