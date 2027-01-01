import Foundation

/// The project calendar found in an MS Project file.
public struct ImportedCalendar: Sendable {
    public var name: String
    public var week: WorkingWeek
    /// `calendarId` is empty; the project that takes them over sets its own.
    public var exceptions: [CalendarException]
    /// Recurring days and alternative weeks that have no counterpart here
    public var skippedCount: Int
}

enum MSPDICalendarWriter {
    /// MS Project counts from Sunday = 1.
    private static let dayTypes = [2, 3, 4, 5, 6, 7, 1]

    private static func time(_ minute: Int) -> String { String(format: "%02d:%02d:00", minute / 60 % 24, minute % 60) }

    static func defaultTimes(_ calendar: WorkCalendar) -> String {
        let hours = CalendarCalculator(workingWeek: calendar.workingWeek).typicalDay
        guard let first = hours.first, let last = hours.last else { return "" }
        return "\n  <DefaultStartTime>\(time(first.start))</DefaultStartTime>\n  <DefaultFinishTime>\(time(last.end))</DefaultFinishTime>"
    }

    /// The project calendar has UID 1; every resource with days off gets one that is based on it.
    static func xml(
        _ calendar: WorkCalendar, exceptions: [CalendarException],
        resources: [(uid: Int, name: String, leaves: [CalendarException])], escape: (String) -> String
    ) -> String {
        func working(_ hours: [CalendarCalculator.Interval], indent: String) -> String {
            guard !hours.isEmpty else { return "\n\(indent)<DayWorking>0</DayWorking>" }
            var text = "\n\(indent)<DayWorking>1</DayWorking>\n\(indent)<WorkingTimes>"
            for h in hours {
                text += "\n\(indent)  <WorkingTime><FromTime>\(time(h.start))</FromTime><ToTime>\(time(h.end))</ToTime></WorkingTime>"
            }
            return text + "\n\(indent)</WorkingTimes>"
        }

        func entry(uid: Int, name: String, base: Int?, weekDays: String, days: [SpecialDay]) -> String {
            var xml = """

                <Calendar>
                  <UID>\(uid)</UID>
                  <Name>\(escape(name))</Name>
                  <IsBaseCalendar>\(base == nil ? 1 : 0)</IsBaseCalendar>
                  <BaseCalendarUID>\(base ?? -1)</BaseCalendarUID>\(weekDays)
            """
            if !days.isEmpty {
                xml += "\n      <Exceptions>"
                for day in days {
                    xml += """

                            <Exception>
                              <EnteredByOccurrences>0</EnteredByOccurrences>
                              <TimePeriod>
                                <FromDate>\(date(day.first))T00:00:00</FromDate>
                                <ToDate>\(date(day.last))T23:59:00</ToDate>
                              </TimePeriod>
                              <Occurrences>\(day.last - day.first + 1)</Occurrences>
                              <Name>\(escape(day.name))</Name>
                              <Type>1</Type>\(working(day.hours, indent: "          "))
                            </Exception>
                    """
                }
                xml += "\n      </Exceptions>"
            }
            return xml + "\n    </Calendar>"
        }

        var week = "\n      <WeekDays>"
        for (index, day) in calendar.workingWeek.days.enumerated().sorted(by: { dayTypes[$0.offset] < dayTypes[$1.offset] }) {
            let hours = day.compactMap(\.minutes).sorted { $0.start < $1.start }
            week += "\n        <WeekDay>\n          <DayType>\(dayTypes[index])</DayType>\(working(hours, indent: "          "))\n        </WeekDay>"
        }
        week += "\n      </WeekDays>"

        let calculator = CalendarCalculator(workingWeek: calendar.workingWeek, exceptions: exceptions)
        var xml = "\n  <Calendars>"
        xml += entry(uid: 1, name: calendar.name, base: nil, weekDays: week, days: projectDays(exceptions, calculator))
        for resource in resources {
            xml += entry(uid: resource.uid, name: resource.name, base: 1, weekDays: "", days: leaveDays(resource.leaves, calculator))
        }
        return xml + "\n  </Calendars>"
    }

    private static func date(_ day: Int64) -> String {
        let parts = DateText.format(day * 86_400).split(separator: ".")
        return parts.reversed().joined(separator: "-")
    }

    private struct SpecialDay {
        var id: String
        var name: String
        var first: Int64
        var last: Int64
        var hours: [CalendarCalculator.Interval]
    }

    private static func projectDays(_ exceptions: [CalendarException], _ calculator: CalendarCalculator) -> [SpecialDay] {
        func rank(_ ex: CalendarException) -> Int { ex.isWorking ? 2 : ex.intervals == nil ? 1 : 0 }
        return specialDays(exceptions, rank: rank) { start, ex in
            // Half a holiday on a free day changes nothing
            if rank(ex) == 0 && calculator.dayKind(onDayStart: start) == .dayOff { return nil }
            return calculator.workingIntervals(onDayStart: start)
        }
    }

    /// An exception of a resource replaces the day of the project calendar, so half a day off is
    /// written with what remains of that day's hours.
    private static func leaveDays(_ leaves: [CalendarException], _ calculator: CalendarCalculator) -> [SpecialDay] {
        specialDays(leaves.filter { !$0.isWorking }, rank: { -(ResourceLoadEngine.leaveStart($0) ?? 0) }) { start, leave in
            guard let from = ResourceLoadEngine.leaveStart(leave) else { return [] }
            let usual = calculator.workingIntervals(onDayStart: start)
            let hours = CalendarCalculator.hours(usual, until: from)
            return hours.elementsEqual(usual, by: ==) ? nil : hours
        }
    }

    /// Every day at most once with its final hours, because MS Project allows no overlapping exceptions.
    /// Days for which `hours` returns nil are left out.
    private static func specialDays(
        _ exceptions: [CalendarException], rank: (CalendarException) -> Int,
        hours: (Int64, CalendarException) -> [CalendarCalculator.Interval]?
    ) -> [SpecialDay] {
        var owner: [Int64: CalendarException] = [:]
        for ex in exceptions where ex.endDate >= ex.startDate {
            let first = ex.startDate / 86_400
            for day in first...min(ex.endDate / 86_400, first + 3660) {
                if let known = owner[day], rank(known) >= rank(ex) { continue }
                owner[day] = ex
            }
        }
        var result: [SpecialDay] = []
        for (day, ex) in owner.sorted(by: { $0.key < $1.key }) {
            guard let hours = hours(day * 86_400, ex) else { continue }
            if let last = result.last, last.id == ex.id, last.last == day - 1, last.hours.elementsEqual(hours, by: ==) {
                result[result.count - 1].last = day
            } else {
                result.append(SpecialDay(id: ex.id, name: ex.name, first: day, last: day, hours: hours))
            }
        }
        return result
    }
}

/// Collects `<Calendar>` elements while the importer walks through the file.
struct MSPDICalendarReader {
    private struct Day {
        var type = -1
        var working = false
        var times: [WorkingInterval] = []
        var from: Int64?
        var to: Int64?
    }
    private struct Special {
        var name = ""
        var working = false
        var times: [WorkingInterval] = []
        var from: Int64?
        var to: Int64?
        var type = 1
        var period = 1
        var month: Int?
        var monthDay: Int?
    }
    private struct Entry {
        var uid = 0
        var name = ""
        var isBase = false
        var baseUID = -1
        var days: [Day] = []
        var specials: [Special] = []
        var otherWeeks = 0
    }

    private var entries: [Entry] = []
    private var entry: Entry?
    private var day: Day?
    private var special: Special?
    private var fromTime = ""
    private var toTime = ""
    private var isInOtherWeek = false

    var isReading: Bool { entry != nil }

    mutating func start(_ element: String, parent: String?) {
        if entry == nil {
            if element == "Calendar", parent == "Calendars" { entry = Entry() }
            return
        }
        switch element {
        case "WorkWeek":
            isInOtherWeek = true
            entry?.otherWeeks += 1
        case "WeekDay" where !isInOtherWeek: day = Day()
        case "Exception": special = Special()
        case "WorkingTime": (fromTime, toTime) = ("", "")
        default: break
        }
    }

    mutating func end(_ element: String, parent: String?, value: String, date: (String) -> Int64?) {
        switch element {
        case "Calendar":
            if let entry { entries.append(entry) }
            entry = nil
        case "WorkWeek": isInOtherWeek = false
        case "WeekDay" where !isInOtherWeek:
            if let day { entry?.days.append(day) }
            day = nil
        case "Exception":
            if let special { entry?.specials.append(special) }
            special = nil
        case "FromTime": fromTime = String(value.prefix(5))
        case "ToTime": toTime = String(value.prefix(5))
        case "WorkingTime":
            let time = WorkingInterval(start: fromTime, end: toTime == "00:00" ? "24:00" : toTime)
            guard time.minutes != nil else { break }
            day?.times.append(time)
            special?.times.append(time)
        case "DayWorking":
            day?.working = value == "1"
            special?.working = value == "1"
        case "FromDate":
            day?.from = date(value)
            special?.from = date(value)
        case "ToDate":
            day?.to = date(value)
            special?.to = date(value)
        case "DayType": day?.type = Int(value) ?? -1
        case "Name" where parent == "Calendar": entry?.name = value
        case "Name" where parent == "Exception": special?.name = value
        case "UID" where parent == "Calendar": entry?.uid = Int(value) ?? 0
        case "IsBaseCalendar": entry?.isBase = value == "1"
        case "BaseCalendarUID": entry?.baseUID = Int(value) ?? -1
        case "Type": special?.type = Int(value) ?? 1
        case "Period": special?.period = Int(value) ?? 1
        case "Month": special?.month = Int(value).flatMap { (0...11).contains($0) ? $0 : nil }
        case "MonthDay": special?.monthDay = Int(value)
        default: break
        }
    }

    private func projectEntry(uid: Int?) -> Entry? {
        entries.first { $0.uid == uid } ?? entries.first(where: \.isBase) ?? entries.first
    }

    /// From the base calendar to the entry itself, so that the latter wins
    private func chain(to entry: Entry) -> [Entry] {
        var chain = [entry]
        while let base = entries.first(where: { $0.uid == chain[0].baseUID }), !chain.contains(where: { $0.uid == base.uid }) {
            chain.insert(base, at: 0)
        }
        return chain
    }

    private static func week(_ chain: [Entry]) -> WorkingWeek {
        var days = WorkingWeek.standard.days
        for d in chain.flatMap(\.days) where (1...7).contains(d.type) {
            let index = (d.type + 5) % 7 // Sunday = 1 becomes the last day
            days[index] = !d.working ? [] : d.times.isEmpty ? WorkingWeek.standard.mon : d.times
        }
        var week = WorkingWeek.standard
        week.days = days
        return week
    }

    private static func specials(_ entry: Entry) -> [Special] {
        // Files of MS Project 2003 list special days among the week days
        !entry.specials.isEmpty ? entry.specials : entry.days.filter { $0.type == 0 }.map {
            Special(working: $0.working, times: $0.times, from: $0.from, to: $0.to)
        }
    }

    /// The calendar with the given UID, or the first base calendar.
    func calendar(uid: Int?) -> ImportedCalendar? {
        guard let entry = projectEntry(uid: uid) else { return nil }
        let chain = chain(to: entry)
        let week = Self.week(chain)
        // Nothing could ever be scheduled
        guard !week.typicalDay.isEmpty else { return nil }

        var result = ImportedCalendar(name: entry.name, week: week, exceptions: [], skippedCount: chain.reduce(0) { $0 + $1.otherWeeks })
        for special in chain.flatMap(Self.specials) {
            let ranges = Self.ranges(special)
            if ranges.isEmpty { result.skippedCount += 1 }
            for range in ranges { result.exceptions += Self.exceptions(special, days: range, week: week) }
        }
        return result
    }

    /// The days on which a resource with calendar `uid` works less than the project, and the number of
    /// entries that say something else, such as extra hours or different week days.
    func leaves(uid: Int, projectUID: Int?) -> (leaves: [CalendarException], skippedCount: Int) {
        guard let entry = entries.first(where: { $0.uid == uid }), let project = projectEntry(uid: projectUID) else { return ([], 0) }
        let projectChain = chain(to: project)
        let whole = chain(to: entry)
        let own = whole.filter { e in !projectChain.contains { $0.uid == e.uid } }
        guard !own.isEmpty else { return ([], 0) }

        let imported = calendar(uid: projectUID)
        let calculator = CalendarCalculator(workingWeek: imported?.week ?? .standard, exceptions: imported?.exceptions ?? [])
        var skipped = own.reduce(0) { $0 + $1.otherWeeks }
        let usualWeek = CalendarCalculator(workingWeek: Self.week(projectChain)), ownWeek = CalendarCalculator(workingWeek: Self.week(whole))
        let monday: Int64 = 4 * 86_400
        if (0..<7).contains(where: { day in
            let start = monday + Int64(day) * 86_400
            return !usualWeek.workingIntervals(onDayStart: start).elementsEqual(ownWeek.workingIntervals(onDayStart: start), by: ==)
        }) { skipped += 1 }

        var leaves: [CalendarException] = []
        for special in own.flatMap(Self.specials) {
            let ranges = Self.ranges(special)
            var isSkipped = ranges.isEmpty
            for range in ranges {
                func add(_ days: ClosedRange<Int64>, until: Int?) {
                    var leave = CalendarException(
                        calendarId: "", name: special.name.isEmpty ? L("İzin") : special.name,
                        startDate: days.lowerBound * 86_400, endDate: days.upperBound * 86_400 + 86_399
                    )
                    leave.intervals = until.map { [WorkingInterval(startMinute: 0, endMinute: $0)] }
                    leaves.append(leave)
                }
                guard special.working else {
                    add(range, until: nil)
                    continue
                }
                let hours = (special.times.isEmpty ? WorkingWeek.standard.mon : special.times).compactMap(\.minutes).sorted { $0.start < $1.start }
                let end = hours.map(\.end).max() ?? 0
                var first: Int64? // of consecutive days that stop early
                for day in range {
                    let usual = calculator.workingIntervals(onDayStart: day * 86_400)
                    let isSame = hours.elementsEqual(usual, by: ==)
                    if !isSame, hours.elementsEqual(CalendarCalculator.hours(usual, until: end), by: ==) {
                        first = first ?? day
                        continue
                    }
                    if !isSame { isSkipped = true }
                    if let start = first { add(start...(day - 1), until: end) }
                    first = nil
                }
                if let start = first { add(start...range.upperBound, until: end) }
            }
            if isSkipped { skipped += 1 }
        }
        return (leaves, skipped)
    }

    private static func ranges(_ special: Special) -> [ClosedRange<Int64>] {
        guard let from = special.from, let to = special.to, to >= from else { return [] }
        let all = (from / 86_400)...(to / 86_400)
        switch special.type {
        case 2: // Every year on the same date; the period spans all years
            guard let month = special.month, let day = special.monthDay,
                  let firstYear = Int(DateText.format(from).suffix(4)), let lastYear = Int(DateText.format(to).suffix(4)) else { return [] }
            return (firstYear...lastYear).compactMap { year in
                DateText.parse("\(day).\(month + 1).\(year)", defaultYear: year).map { $0 / 86_400 }
            }.filter(all.contains).map { $0...$0 }
        case 1 where special.period <= 1 && all.count <= 3660: return [all]
        default: return []
        }
    }

    private static func exceptions(_ special: Special, days: ClosedRange<Int64>, week: WorkingWeek) -> [CalendarException] {
        let name = special.name.isEmpty ? (special.working ? L("Çalışma Günü") : L("Tatil")) : special.name
        func make(_ range: ClosedRange<Int64>, working: Bool, hours: [WorkingInterval]? = nil) -> CalendarException {
            var ex = CalendarException(
                calendarId: "", name: name, startDate: range.lowerBound * 86_400, endDate: range.upperBound * 86_400 + 86_399, isWorking: working
            )
            ex.intervals = hours
            return ex
        }
        guard special.working else { return [make(days, working: false)] }
        guard !special.times.isEmpty else { return [make(days, working: true)] }

        let plain = CalendarCalculator(workingWeek: week)
        let hours = special.times.compactMap(\.minutes).sorted { $0.start < $1.start }
        let end = hours.map(\.end).max() ?? 0
        return days.map { day in
            let start = day * 86_400
            let usual = plain.workingIntervals(onDayStart: start)
            if usual.isEmpty && hours.elementsEqual(plain.typicalDay, by: ==) { return make(day...day, working: true) }
            // Usual hours that stop early are half a holiday
            let limit = [WorkingInterval(startMinute: 0, endMinute: end)]
            let half = make(day...day, working: false, hours: limit)
            let shortened = CalendarCalculator(workingWeek: week, exceptions: [half]).workingIntervals(onDayStart: start)
            if !hours.elementsEqual(usual, by: ==), hours.elementsEqual(shortened, by: ==) { return half }
            return make(day...day, working: true, hours: special.times)
        }
    }
}
