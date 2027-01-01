import Charts
import ProjeMACCore
import SwiftUI

/// Expected progress over time with the real progress of today.
struct ProgressCurveView: View {
    let summary: DashboardSummary
    let formats: RegionalFormat
    var baselineName = L("Baseline")
    @State private var hoveredTime: Int64?

    private var hovered: DashboardSummary.CurvePoint? {
        hoveredTime.flatMap { time in summary.curve.min { abs($0.date - time) < abs($1.date - time) } }
    }

    /// Dates of the plan have no time zone, so they are drawn and written in GMT.
    private static let gmt = TimeZone(secondsFromGMT: 0) ?? .current
    private func date(_ time: Int64) -> Date { Date(timeIntervalSince1970: TimeInterval(time)) }
    private var showsToday: Bool { (summary.curve.first?.date ?? 0)...(summary.curve.last?.date ?? 0) ~= summary.now }

    private var axisFormat: Date.FormatStyle {
        let days = ((summary.curve.last?.date ?? 0) - (summary.curve.first?.date ?? 0)) / 86_400
        var style = Date.FormatStyle(locale: AppLanguage.current.locale, timeZone: Self.gmt)
        style = days > 400 ? style.month(.abbreviated).year() : style.day().month(.abbreviated)
        return style
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                legend(L("Güncel takvim"), DashboardColor.series)
                if summary.hasBaseline { legend(baselineName, DashboardColor.baseline) }
                if showsToday {
                    HStack(spacing: 5) {
                        Circle().fill(DashboardColor.good).frame(width: 9, height: 9)
                        Text(L("Gerçekleşen (bugün)"))
                    }
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            chart
        }
    }

    private func legend(_ name: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Capsule().fill(color).frame(width: 14, height: 3)
            Text(name)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(summary.curve) { point in
                AreaMark(x: .value(L("Tarih"), date(point.date)), y: .value(L("Beklenen"), point.scheduled))
                    .foregroundStyle(DashboardColor.series.opacity(0.10))
            }
            if summary.hasBaseline {
                ForEach(summary.curve) { point in
                    LineMark(x: .value(L("Tarih"), date(point.date)), y: .value(L("Beklenen"), point.baseline ?? 0), series: .value(L("Seri"), L("Baseline")))
                        .foregroundStyle(DashboardColor.baseline)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            ForEach(summary.curve) { point in
                LineMark(x: .value(L("Tarih"), date(point.date)), y: .value(L("Beklenen"), point.scheduled), series: .value(L("Seri"), L("Güncel")))
                    .foregroundStyle(DashboardColor.series)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            if showsToday {
                RuleMark(x: .value(L("Bugün"), date(summary.now)))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                PointMark(x: .value(L("Bugün"), date(summary.now)), y: .value(L("Gerçekleşen"), summary.percent))
                    .symbol {
                        Circle().fill(DashboardColor.good).frame(width: 11, height: 11)
                            .overlay(Circle().stroke(DashboardColor.card, lineWidth: 2))
                    }
                    .annotation(position: .trailing, spacing: 6) {
                        if hovered == nil {
                            Text(formats.wholePercent(summary.percent)).font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 4)
                                .background(DashboardColor.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 4))
                        }
                    }
            }
            if let hovered {
                RuleMark(x: .value(L("Seçilen"), date(hovered.date)))
                    .foregroundStyle(Color.primary.opacity(0.35))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, spacing: 0, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        tooltip(hovered)
                    }
            }
        }
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 25, 50, 75, 100]) { value in
                AxisGridLine().foregroundStyle(DashboardColor.grid)
                AxisValueLabel { Text(formats.wholePercent(value.as(Double.self) ?? 0)).monospacedDigit() }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { _ in
                AxisTick().foregroundStyle(DashboardColor.grid)
                AxisValueLabel(format: axisFormat)
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onContinuousHover { phase in
                        guard case .active(let location) = phase, let plot = proxy.plotFrame else {
                            hoveredTime = nil
                            return
                        }
                        hoveredTime = proxy.value(atX: location.x - geo[plot].minX, as: Date.self).map { Int64($0.timeIntervalSince1970) }
                    }
            }
        }
        .frame(minHeight: 200)
        .environment(\.timeZone, Self.gmt)
        .accessibilityLabel(L("Zamana göre beklenen ilerleme. Bugün beklenen \(formats.wholePercent(summary.plannedPercent)), gerçekleşen \(formats.wholePercent(summary.percent))."))
    }

    private func tooltip(_ point: DashboardSummary.CurvePoint) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(formats.date(point.date)).foregroundStyle(.secondary)
            Text(L("Güncel takvim: \(formats.wholePercent(point.scheduled))")).fontWeight(.semibold)
            if let baseline = point.baseline { Text("\(baselineName): \(formats.wholePercent(baseline))") }
        }
        .font(.system(size: 11))
        .padding(8)
        .background(DashboardColor.card, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.primary.opacity(0.15)))
    }
}
