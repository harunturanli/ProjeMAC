import Foundation
import Testing
@testable import ProjeMACCore

@Suite("Aşama 2 — CalendarCalculator Birim Testleri")
struct CalendarCalculatorTests {

    private func utcEpoch(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9, _ minute: Int = 0) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = year; comps.month = month; comps.day = day; comps.hour = hour; comps.minute = minute
        return Int64(cal.date(from: comps)!.timeIntervalSince1970)
    }

    @Test("Hafta sonunu ve öğle arasını doğru atlar")
    func skipsWeekendAndLunchBreak() {
        let calc = CalendarCalculator(workingWeek: .standard)
        // Cuma 2026-01-02 09:00 UTC + 1 iş günü (480 dk) -> Cuma 18:00
        let fri9 = utcEpoch(2026, 1, 2, 9, 0)
        let fri18 = calc.addWorkingMinutes(480, to: fri9)
        #expect(fri18 == utcEpoch(2026, 1, 2, 18, 0))

        // Cuma 09:00 + 2 iş günü (960 dk) -> Pazartesi 2026-01-05 18:00 (Cumartesi & Pazar atlanır)
        let mon18 = calc.addWorkingMinutes(960, to: fri9)
        #expect(mon18 == utcEpoch(2026, 1, 5, 18, 0))

        // Geriye doğru (negatif) çalışma dakikası: Pazartesi 18:00 - 960 dk -> Cuma 09:00
        let backToFri9 = calc.addWorkingMinutes(-960, to: mon18)
        #expect(backToFri9 == fri9)
    }

    @Test("Türkiye 29 Ekim Cumhuriyet Bayramı tatilini otomatik atlar")
    func skipsTurkeyHoliday() {
        // 29 Ekim 2026 Perşembe tatil olsun
        let oct29Start = utcEpoch(2026, 10, 29, 0, 0)
        let holiday = CalendarException(
            calendarId: "cal-1",
            name: "Cumhuriyet Bayramı",
            startDate: oct29Start,
            endDate: oct29Start + 86_399,
            isWorking: false
        )
        let calc = CalendarCalculator(workingWeek: .standard, exceptions: [holiday])

        // 28 Ekim Çarşamba 09:00 + 2 iş günü (960 dk) -> 29 Ekim atlanır -> 30 Ekim Cuma 18:00
        let wed9 = utcEpoch(2026, 10, 28, 9, 0)
        let finish = calc.addWorkingMinutes(960, to: wed9)
        #expect(finish == utcEpoch(2026, 10, 30, 18, 0))

        // Aradaki çalışma dakikası tam 960 dk olmalı
        #expect(calc.workingMinutesBetween(start: wed9, end: finish) == 960)
    }
}
