import Foundation
import ProjeMACCore

/// The project calendar: weekly working hours, holidays and other special days.
extension ProjectViewModel {
    public var activeCalendar: WorkCalendar? {
        calendars.first { $0.id == project.defaultCalendarId } ?? calendars.first(where: \.isBaseCalendar) ?? calendars.first
    }

    /// Replaces the working week and all special days in one undo step, and the region when there is a new one.
    public func updateCalendar(week: WorkingWeek, exceptions: [CalendarException], region newRegion: RegionalSettings? = nil) {
        guard let calendar = activeCalendar else {
            showToast(L("Takvim bulunamadı."))
            return
        }
        let weekChanged = week != calendar.workingWeek
        let sorted = exceptions.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        let newRegion = newRegion ?? region
        guard weekChanged || sorted != calendarExceptions || newRegion != region else { return }
        recordUndo(L("Çalışma Takvimi"))

        let old = activeCalendarCalculator
        calendarExceptions = sorted
        if weekChanged { replaceWeek(week, from: old) }
        if newRegion != region {
            project.currencyCode = currency(for: newRegion)
            region = newRegion
        }

        let finish = project.finishDate
        Task {
            await rescheduleAndPersist()
            if let new = project.finishDate, let finish, !DateText.isSameDay(new, finish) {
                showToast(L("Takvim güncellendi. Proje bitişi: \(formats.date(new))"))
            } else {
                showToast(L("Takvim güncellendi."))
            }
        }
    }

    /// Durations in days and the hours tasks begin at follow the new week.
    func replaceWeek(_ week: WorkingWeek, from old: CalendarCalculator? = nil) {
        guard let id = activeCalendar?.id, let index = calendars.firstIndex(where: { $0.id == id }) else { return }
        let old = old ?? activeCalendarCalculator
        calendars[index].workingWeek = week
        keepDurationsInDays(newMinutesPerDay: week.typicalDayMinutes)
        project.hoursPerWeek = Double(week.days.map(WorkingWeek.minutes).reduce(0, +)) / 60
        followWorkingHours(from: old, to: activeCalendarCalculator)
    }

    /// A task of 3 days stays a task of 3 days when the working day gets shorter or longer.
    private func keepDurationsInDays(newMinutesPerDay new: Int) {
        let old = project.minutesPerDay
        guard new > 0, new != old else { return }
        // Whole and half days are what the table shows as days; hours and minutes stay as they are
        func scaled(_ minutes: Int) -> Int { minutes * 2 % old == 0 ? minutes * new / old : minutes }
        changeTasks { tasks in
            for i in tasks.indices where tasks[i].taskType == .task {
                tasks[i].durationMinutes = scaled(tasks[i].durationMinutes)
            }
        }
        dependencies = dependencies.map { link in
            var link = link
            link.lagMinutes = scaled(link.lagMinutes)
            return link
        }
        project.hoursPerDay = Double(new) / 60
    }

    /// Fixed dates mean "the start of that day" or "the end of that day". Left at the old hour,
    /// a one-day task would begin an hour late and end on the next day.
    private func followWorkingHours(from old: CalendarCalculator, to new: CalendarCalculator) {
        func moved(_ epoch: Int64) -> Int64 {
            let day = epoch - ((epoch % 86_400) + 86_400) % 86_400
            let minute = Int((epoch - day) / 60)
            let before = [old.workingIntervals(onDayStart: day), old.typicalDay].filter { !$0.isEmpty }
            let today = new.workingIntervals(onDayStart: day)
            let after = today.isEmpty ? new.typicalDay : today
            guard let first = after.first, let last = after.last else { return epoch }
            if before.contains(where: { $0.first?.start == minute }) { return day + Int64(first.start * 60) }
            if before.contains(where: { $0.last?.end == minute }) { return day + Int64(last.end * 60) }
            return epoch
        }
        project.startDate = moved(project.startDate)
        changeTasks { tasks in
            for i in tasks.indices {
                tasks[i].constraintDate = tasks[i].constraintDate.map(moved)
                if tasks[i].schedulingMode == .manual && tasks[i].taskType != .summary { tasks[i].startDate = moved(tasks[i].startDate) }
            }
        }
    }

    // MARK: Region

    /// The week with the free days of a new country. A week whose free days the user has chosen stays as it is.
    func week(_ week: WorkingWeek, from old: RegionalSettings? = nil, for new: RegionalSettings) -> WorkingWeek {
        let free = Set(week.days.indices.filter { WorkingWeek.minutes(in: week.days[$0]) == 0 })
        let weekend = RegionalFormat(new).weekend
        guard free == RegionalFormat(old ?? region).weekend, free != weekend, weekend.count < 7 else { return week }
        var result = week
        result.days = week.days.enumerated().map { i, day in
            weekend.contains(i) ? [] : day.isEmpty ? week.typicalDay : day
        }
        return result
    }

    /// The currency of a new country, as long as the project has no amounts and no currency chosen by the user.
    func currency(for new: RegionalSettings) -> String {
        let hasAmounts = tasks.contains { $0.fixedCost != 0 || $0.calculatedCost != 0 }
            || resources.contains { $0.standardRate != 0 || $0.overtimeRate != 0 || $0.costPerUse != 0 }
        guard !hasAmounts, new.country != region.country, project.currencyCode == formats.defaultCurrency else { return project.currencyCode }
        return RegionalFormat(new).defaultCurrency
    }

    // MARK: Holidays

    /// Holidays of a country that the calendar does not have yet; all years of the data without `years`.
    func missingHolidays(in country: String, years: ClosedRange<Int>? = nil) throws -> [CalendarException] {
        guard let calendar = activeCalendar else { throw UserError(L("Takvim bulunamadı.")) }
        let catalog = try HolidayStore.catalog()
        return HolidayCatalog.missing(
            catalog.holidays(in: country, years: years ?? catalog.years), in: calendarExceptions, calendarId: calendar.id
        )
    }
}
