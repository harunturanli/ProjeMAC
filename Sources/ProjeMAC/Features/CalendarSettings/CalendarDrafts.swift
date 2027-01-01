import Foundation
import ProjeMACCore

/// One weekday as edited in the calendar sheet: start, end and at most one break.
struct DayDraft: Equatable {
    static var names: [String] { [L("Pazartesi"), L("Salı"), L("Çarşamba"), L("Perşembe"), L("Cuma"), L("Cumartesi"), L("Pazar")] }

    var isWorking: Bool
    var start = 9 * 60
    var end = 18 * 60
    var hasBreak = true
    var breakStart = 12 * 60
    var breakEnd = 13 * 60
    /// Kept as they are while nothing is edited; they may have more than one break.
    private var original: [WorkingInterval]

    init(_ intervals: [WorkingInterval]) {
        original = intervals
        let minutes = intervals.compactMap(\.minutes).sorted { $0.start < $1.start }
        isWorking = !minutes.isEmpty
        guard let first = minutes.first, let last = minutes.last else { return }
        start = first.start
        end = last.end
        hasBreak = minutes.count > 1
        if hasBreak {
            breakStart = first.end
            breakEnd = minutes[1].start
        }
    }

    /// Midnight as the end means the end of the day.
    private var lastMinute: Int { end == 0 ? 1440 : end }

    var problem: String? {
        guard isWorking else { return nil }
        if lastMinute <= start { return L("Bitiş, başlangıçtan sonra olmalı.") }
        if hasBreak && !(start < breakStart && breakStart < breakEnd && breakEnd < lastMinute) {
            return L("Mola, çalışma saatlerinin içinde olmalı.")
        }
        return nil
    }

    var intervals: [WorkingInterval] {
        guard isWorking else { return [] }
        if self == DayDraft(original) { return original }
        guard hasBreak else { return [WorkingInterval(startMinute: start, endMinute: lastMinute)] }
        return [WorkingInterval(startMinute: start, endMinute: breakStart), WorkingInterval(startMinute: breakEnd, endMinute: lastMinute)]
    }

    /// Takes the hours of another day, but not whether it is a working day.
    mutating func copyHours(from other: DayDraft) {
        (start, end, hasBreak, breakStart, breakEnd) = (other.start, other.end, other.hasBreak, other.breakStart, other.breakEnd)
    }
}

/// A holiday or other special day as edited in the calendar sheet.
struct SpecialDayDraft: Identifiable, Equatable {
    enum Kind: String, CaseIterable, Identifiable {
        case holiday = "Tatil"
        case halfDay = "Yarım Gün Tatil"
        case working = "Çalışma Günü"
        var id: String { rawValue }
        var title: String { L(key: rawValue) }
    }

    let id: String
    var name = ""
    var firstDay: Int64
    var lastDay: Int64
    var kind = Kind.holiday
    /// Work ends at this minute on a half day.
    var workUntil = 13 * 60
    private var original: CalendarException?

    init(day: Int64, name: String = "") {
        id = UUID().uuidString
        self.name = name
        firstDay = day
        lastDay = day
    }

    init(_ exception: CalendarException) {
        id = exception.id
        name = exception.name
        firstDay = exception.startDate - exception.startDate % 86_400
        lastDay = exception.endDate - exception.endDate % 86_400
        original = exception
        if exception.isWorking {
            kind = .working
        } else if let hours = exception.intervals {
            kind = .halfDay
            workUntil = hours.compactMap(\.minutes).map(\.end).max() ?? workUntil
        }
    }

    static func dates(_ ex: CalendarException, _ formats: RegionalFormat) -> String {
        let first = formats.date(ex.startDate)
        return DateText.isSameDay(ex.startDate, ex.endDate) ? first : "\(first) – \(formats.date(ex.endDate))"
    }

    /// The kind as shown in a list, with the hour for half days.
    func label(_ formats: RegionalFormat, isLeave: Bool = false) -> String {
        switch kind {
        case .halfDay: return L("Yarım gün (\(formats.time(workUntil))'e kadar)")
        case .holiday: return isLeave ? L("Tam gün") : kind.title
        case .working: return kind.title
        }
    }

    var problem: String? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return L("Bir ad yazın.") }
        if lastDay < firstDay { return L("Son gün, ilk günden önce olamaz.") }
        if lastDay - firstDay > 366 * 86_400 { return L("Bir kayıt en fazla bir yıl sürebilir.") }
        if kind == .halfDay && workUntil == 0 { return L("Çalışmanın bittiği saati seçin.") }
        return nil
    }

    func exception(calendarId: String) -> CalendarException {
        var result = CalendarException(
            id: id, calendarId: calendarId, name: name.trimmingCharacters(in: .whitespaces),
            startDate: firstDay, endDate: lastDay + 86_399, isWorking: kind == .working
        )
        if kind == .halfDay {
            result.intervals = [WorkingInterval(startMinute: 0, endMinute: workUntil)]
        } else if kind == .working, original?.isWorking == true {
            result.workingIntervalsJson = original?.workingIntervalsJson
        }
        return result
    }
}
