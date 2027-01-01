import Foundation

public struct CalendarCalculator: Sendable {
    public let workingWeek: WorkingWeek
    public let exceptions: [CalendarException]
    private let utcCalendar: Calendar

    public init(workingWeek: WorkingWeek = .standard, exceptions: [CalendarException] = []) {
        self.workingWeek = workingWeek
        self.exceptions = exceptions
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        self.utcCalendar = cal
    }

    /// Parses "HH:mm" into minutes since midnight [0, 1440].
    private func parseMinutes(_ hhmm: String) -> Int? {
        let parts = hhmm.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }

    /// Returns working intervals as (startMinute, endMinute) in [0, 1440] for the given UTC day start epoch.
    public func workingIntervals(onDayStart dayStartEpoch: Int64) -> [(start: Int, end: Int)] {
        let dayEndEpoch = dayStartEpoch + 86_400 - 1

        // 1. Check exceptions covering this day
        for ex in exceptions {
            if dayStartEpoch <= ex.endDate && dayEndEpoch >= ex.startDate {
                if !ex.isWorking {
                    return []
                }
                if let json = ex.workingIntervalsJson,
                   let data = json.data(using: .utf8),
                   let decoded = try? JSONDecoder().decode([WorkingInterval].self, from: data) {
                    return decoded.compactMap { iv in
                        guard let s = parseMinutes(iv.start), let e = parseMinutes(iv.end), e > s else { return nil }
                        return (s, e)
                    }.sorted { $0.start < $1.start }
                }
            }
        }

        // 2. Fall back to weekly schedule (1 = Sun, 2 = Mon, ..., 7 = Sat)
        let weekday = utcCalendar.component(.weekday, from: Date(timeIntervalSince1970: TimeInterval(dayStartEpoch)))
        let rawIntervals: [WorkingInterval]
        switch weekday {
        case 2: rawIntervals = workingWeek.mon
        case 3: rawIntervals = workingWeek.tue
        case 4: rawIntervals = workingWeek.wed
        case 5: rawIntervals = workingWeek.thu
        case 6: rawIntervals = workingWeek.fri
        case 7: rawIntervals = workingWeek.sat
        default: rawIntervals = workingWeek.sun
        }

        return rawIntervals.compactMap { iv in
            guard let s = parseMinutes(iv.start), let e = parseMinutes(iv.end), e > s else { return nil }
            return (s, e)
        }.sorted { $0.start < $1.start }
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

            for _ in 0..<3660 {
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

            for _ in 0..<3660 {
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

        while dayStart <= endDayStart && guardDays < 3660 {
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
        struct FixedHoliday: Decodable { let month: Int; let day: Int; let name: String }
        struct ReligiousHoliday: Decodable { let name: String; let start: String; let end: String }
        struct Payload: Decodable { let fixedHolidays: [FixedHoliday]; let religiousHolidays: [ReligiousHoliday] }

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
                    out.append(CalendarException(calendarId: calendarId, name: "\(fh.name) (\(year))", startDate: s, endDate: s + 86_399, isWorking: false))
                }
            }
        }
        for rh in payload.religiousHolidays {
            if let sd = df.date(from: rh.start), let ed = df.date(from: rh.end) {
                let s = Int64(sd.timeIntervalSince1970)
                let e = Int64(ed.timeIntervalSince1970) + 86_399
                out.append(CalendarException(calendarId: calendarId, name: rh.name, startDate: s, endDate: e, isWorking: false))
            }
        }
        return out
    }
}
