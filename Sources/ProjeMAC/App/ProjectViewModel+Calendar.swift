import Foundation
import ProjeMACCore

/// The project calendar: weekly working hours, holidays and other special days.
extension ProjectViewModel {
    public var activeCalendar: WorkCalendar? {
        calendars.first { $0.id == project.defaultCalendarId } ?? calendars.first(where: \.isBaseCalendar) ?? calendars.first
    }

    /// Replaces the working week and all special days in one undo step.
    public func updateCalendar(week: WorkingWeek, exceptions: [CalendarException]) {
        guard let calendar = activeCalendar, let index = calendars.firstIndex(where: { $0.id == calendar.id }) else {
            showToast("Takvim bulunamadı.")
            return
        }
        let weekChanged = week != calendar.workingWeek
        let sorted = exceptions.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) }
        guard weekChanged || sorted != calendarExceptions else { return }
        recordUndo("Çalışma Takvimi")

        let old = activeCalendarCalculator
        if weekChanged { calendars[index].workingWeek = week }
        calendarExceptions = sorted
        if weekChanged {
            keepDurationsInDays(newMinutesPerDay: week.typicalDayMinutes)
            project.hoursPerWeek = Double(week.days.map(WorkingWeek.minutes).reduce(0, +)) / 60
            followWorkingHours(from: old, to: activeCalendarCalculator)
        }

        let finish = project.finishDate
        Task {
            await rescheduleAndPersist()
            if let new = project.finishDate, let finish, !DateText.isSameDay(new, finish) {
                showToast("Takvim güncellendi. Proje bitişi: \(DateText.format(new))")
            } else {
                showToast("Takvim güncellendi.")
            }
        }
    }

    /// A task of 3 days stays a task of 3 days when the working day gets shorter or longer.
    private func keepDurationsInDays(newMinutesPerDay new: Int) {
        let old = project.minutesPerDay
        guard new > 0, new != old else { return }
        // Whole and half days are what the table shows as days; hours and minutes stay as they are
        func scaled(_ minutes: Int) -> Int { minutes * 2 % old == 0 ? minutes * new / old : minutes }
        for i in tasks.indices where tasks[i].taskType == .task {
            tasks[i].durationMinutes = scaled(tasks[i].durationMinutes)
        }
        for i in dependencies.indices { dependencies[i].lagMinutes = scaled(dependencies[i].lagMinutes) }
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
        for i in tasks.indices {
            tasks[i].constraintDate = tasks[i].constraintDate.map(moved)
            if tasks[i].schedulingMode == .manual && tasks[i].taskType != .summary { tasks[i].startDate = moved(tasks[i].startDate) }
        }
    }

    /// Turkish public holidays that are not among `existing`.
    func missingTurkeyHolidays(in existing: [CalendarException]) throws -> [CalendarException] {
        let url = Bundle.main.url(forResource: "TurkeyHolidays", withExtension: "json")
            ?? Bundle.module.url(forResource: "TurkeyHolidays", withExtension: "json")
        guard let url, let calendar = activeCalendar else { throw CocoaError(.fileNoSuchFile) }
        let known = Set(existing.map { "\($0.name)|\($0.startDate)" })
        return try CalendarCalculator.loadTurkeyHolidays(from: Data(contentsOf: url), calendarId: calendar.id)
            .filter { !known.contains("\($0.name)|\($0.startDate)") }
    }

    public func loadTurkeyHolidays() {
        do {
            let missing = try missingTurkeyHolidays(in: calendarExceptions)
            guard let week = activeCalendar?.workingWeek, !missing.isEmpty else {
                showToast("Türkiye tatilleri zaten yüklü.")
                return
            }
            updateCalendar(week: week, exceptions: calendarExceptions + missing)
        } catch {
            showToast("Türkiye tatilleri yüklenemedi: \(error.localizedDescription)")
        }
    }
}
