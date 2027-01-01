import Foundation
import ProjeMACCore
import SwiftUI

struct GanttTimelineHeader: View {
    static let height: CGFloat = 42

    let timelineStart: Int64
    let totalDays: Int
    let pixelsPerDay: CGFloat
    let zoomLevel: GanttZoomLevel
    let workCalendar: CalendarCalculator
    /// 1 is Sunday
    let firstWeekday: Int

    private let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d"; f.timeZone = TimeZone(secondsFromGMT: 0); return f
    }()
    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter(); f.dateFormat = format; f.locale = AppLanguage.current.locale; f.timeZone = TimeZone(secondsFromGMT: 0); return f
    }
    private let monthFmt = Self.formatter("LLLL yyyy")
    private let shortMonthFmt = Self.formatter("LLL")

    var body: some View {
        Canvas { ctx, size in
            let cal: Calendar = {
                var c = Calendar(identifier: .gregorian)
                c.timeZone = TimeZone(secondsFromGMT: 0)!
                return c
            }()

            // Bottom border
            ctx.stroke(
                Path { p in
                    p.move(to: CGPoint(x: 0, y: size.height - 0.5))
                    p.addLine(to: CGPoint(x: size.width, y: size.height - 0.5))
                    p.move(to: CGPoint(x: 0, y: 21))
                    p.addLine(to: CGPoint(x: size.width, y: 21))
                },
                with: .color(Color.secondary.opacity(0.25)),
                lineWidth: 1
            )

            // A month is too narrow for its name in the year view: years above, short month names below
            let showsYears = zoomLevel == .year
            var lastPeriod = 0
            for dayOffset in 0..<totalDays {
                let x = CGFloat(dayOffset) * pixelsPerDay
                let date = Date(timeIntervalSince1970: TimeInterval(timelineStart + Int64(dayOffset) * 86_400))
                let day = cal.dateComponents([.year, .month, .day, .weekday], from: date)
                let period = (day.year ?? 0) * 12 + (showsYears ? 0 : day.month ?? 0)

                // Top tier: Month or year labels
                if period != lastPeriod {
                    lastPeriod = period
                    let label = ctx.resolve(
                        Text(showsYears ? String(day.year ?? 0) : monthFmt.string(from: date))
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(.primary)
                    )
                    // The first period can be cut short; its label must not run into the next one
                    let end = cal.dateInterval(of: showsYears ? .year : .month, for: date)?.end ?? date
                    let space = CGFloat(end.timeIntervalSince(date) / 86_400) * pixelsPerDay
                    if label.measure(in: size).width + 8 <= space {
                        ctx.draw(label, at: CGPoint(x: x + 5, y: 10.5), anchor: .leading)
                    }
                    ctx.stroke(
                        Path { p in p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)) },
                        with: .color(Color.secondary.opacity(0.22)),
                        lineWidth: 1
                    )
                }

                // Bottom tier: Day / Week ticks
                let showLabel: Bool
                switch zoomLevel {
                case .day: showLabel = true
                case .week: showLabel = day.weekday == firstWeekday
                case .month: showLabel = day.day == 1 || day.day == 15
                case .quarter, .year: showLabel = day.day == 1
                }

                if showLabel {
                    let isFree = workCalendar.workingIntervals(onDayStart: Int64(date.timeIntervalSince1970)).isEmpty
                    ctx.draw(
                        Text((showsYears ? shortMonthFmt : dayFmt).string(from: date)).font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(isFree ? .secondary : .primary),
                        at: CGPoint(x: zoomLevel == .day ? x + pixelsPerDay / 2 : x + 3, y: 31.5),
                        anchor: zoomLevel == .day ? .center : .leading
                    )
                }
            }
        }
        .frame(width: max(600, CGFloat(totalDays) * pixelsPerDay), height: Self.height)
        .background(.ultraThinMaterial)
    }
}
