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

    private let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d"; f.timeZone = TimeZone(secondsFromGMT: 0); return f
    }()
    private let monthFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "LLLL yyyy"; f.locale = Locale(identifier: "tr_TR"); f.timeZone = TimeZone(secondsFromGMT: 0); return f
    }()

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

            var lastMonthKey = ""
            for dayOffset in 0..<totalDays {
                let x = CGFloat(dayOffset) * pixelsPerDay
                let date = Date(timeIntervalSince1970: TimeInterval(timelineStart + Int64(dayOffset) * 86_400))
                let monthKey = monthFmt.string(from: date)

                // Top tier: Month labels
                if monthKey != lastMonthKey {
                    lastMonthKey = monthKey
                    ctx.draw(
                        Text(monthKey).font(.system(size: 11, weight: .medium)).foregroundStyle(.primary),
                        at: CGPoint(x: x + 5, y: 10.5),
                        anchor: .leading
                    )
                    ctx.stroke(
                        Path { p in p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)) },
                        with: .color(Color.secondary.opacity(0.22)),
                        lineWidth: 1
                    )
                }

                // Bottom tier: Day / Week ticks
                let weekday = cal.component(.weekday, from: date)
                let showLabel: Bool
                switch zoomLevel {
                case .day: showLabel = true
                case .week: showLabel = weekday == 2
                case .month: showLabel = cal.component(.day, from: date) == 1 || cal.component(.day, from: date) == 15
                case .quarter, .year: showLabel = cal.component(.day, from: date) == 1
                }

                if showLabel {
                    let isFree = workCalendar.workingIntervals(onDayStart: Int64(date.timeIntervalSince1970)).isEmpty
                    ctx.draw(
                        Text(dayFmt.string(from: date)).font(.system(size: 10.5).monospacedDigit())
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
