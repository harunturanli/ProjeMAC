import ProjeMACCore
import SwiftUI

/// The state of the project at a glance.
struct DashboardView: View {
    @ObservedObject var vm: ProjectViewModel
    /// Fixed in tests
    var now = DashboardSummary.currentTime()
    /// Names the baseline in plain words; see `CustomerDashboardPage`
    var isForCustomer = false

    private static let spacing: CGFloat = 14

    var body: some View {
        Group {
            if let summary = vm.dashboardSummary(now: now) {
                GeometryReader { geo in
                    ScrollView {
                        page(summary, width: min(1500, geo.size.width) - 40)
                            .padding(20)
                            .frame(maxWidth: .infinity)
                    }
                }
            } else {
                ContentUnavailableView(
                    L("Gösterilecek veri yok"), systemImage: "chart.bar.xaxis",
                    description: Text(L("Görev ekledikçe projenin durumu burada özetlenir."))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(DashboardColor.page)
    }

    private func money(_ amount: Double) -> String { vm.formats.money(amount, currencyCode: vm.project.currencyCode) }

    private var baselineName: String { isForCustomer ? L("İlk plan") : L("Baseline") }
    private var comparedToBaseline: String { isForCustomer ? L("İlk plana göre") : L("Baseline'a göre") }

    /// What a customer may see of the page.
    func customerPage(_ s: DashboardSummary, width: CGFloat) -> some View {
        let next = s.milestones.first { $0.status != .done }
        return VStack(spacing: Self.spacing) {
            row([0.4, 0.6], width, isWide: true) { hero(s) } _: {
                grid([
                    finishTile(s), remainingTile(s),
                    DashboardTile(
                        icon: "checklist", title: L("Tamamlanan İş"), value: "\(s.counts[.done] ?? 0) / \(s.taskCount + s.milestoneCount)",
                        note: L("Kilometre taşları dahil")
                    ),
                    DashboardTile(
                        icon: "flag", title: L("Sıradaki Kilometre Taşı"), value: next.map { vm.formats.date($0.date) } ?? "–",
                        note: next?.name ?? (s.milestones.isEmpty ? L("Kilometre taşı yok") : L("Hepsi tamamlandı"))
                    )
                ], columns: 2)
            }
            row([0.62, 0.38], width, isWide: true) { curveCard(s) } _: { statusCard(s) }
            if !s.milestones.isEmpty { milestoneCard(s, count: 5) }
            if !s.phases.isEmpty { phaseCard(s) }
        }
        .frame(width: width)
    }

    private func curveCard(_ s: DashboardSummary) -> some View {
        DashboardCard(title: L("İlerleme Eğrisi"), subtitle: L("Takvime göre bitmiş olması gereken iş oranı")) {
            ProgressCurveView(summary: s, formats: vm.formats, baselineName: baselineName)
        }
    }

    private func page(_ s: DashboardSummary, width: CGFloat) -> some View {
        let isWide = width >= 1000
        return VStack(spacing: Self.spacing) {
            row([0.3, 0.7], width, isWide: isWide) { hero(s) } _: { tiles(s, isWide: width >= 640) }
            row([0.66, 0.34], width, isWide: isWide) {
                curveCard(s)
            } _: { statusCard(s) }
            if !s.milestones.isEmpty { milestoneCard(s, count: isWide ? 6 : 4) }
            row([0.5, 0.5], width, isWide: isWide) { phaseCard(s) } _: { costCard(s) }
            row([0.5, 0.5], width, isWide: isWide) { workloadCard(s) } _: { attentionCard(s) }
        }
        .frame(width: max(0, width))
    }

    /// Two cards of equal height side by side, or one below the other in a narrow window.
    @ViewBuilder
    private func row<A: View, B: View>(
        _ shares: [CGFloat], _ width: CGFloat, isWide: Bool, @ViewBuilder _ first: () -> A, @ViewBuilder _ second: () -> B
    ) -> some View {
        if isWide {
            HStack(spacing: Self.spacing) {
                first().frame(width: (width - Self.spacing) * shares[0])
                second().frame(width: (width - Self.spacing) * shares[1])
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            first()
            second()
        }
    }

    // MARK: Headline

    private func verdict(_ s: DashboardSummary) -> (icon: String, color: Color, text: String) {
        let difference = Int(s.percent.rounded()) - Int(s.plannedPercent.rounded())
        if s.percent >= 100 { return ("checkmark.circle.fill", DashboardColor.good, L("Proje tamamlandı")) }
        if s.now < s.start, s.percent == 0 { return ("calendar", DashboardColor.neutral, L("\(vm.formats.date(s.start)) tarihinde başlıyor")) }
        if difference < -1 { return ("exclamationmark.triangle.fill", DashboardColor.critical, L("Planın \(-difference) puan gerisinde")) }
        if difference > 1 { return ("arrow.up.circle.fill", DashboardColor.good, L("Planın \(difference) puan önünde")) }
        return ("checkmark.circle.fill", DashboardColor.good, L("Plana uygun ilerliyor"))
    }

    private func expected(_ s: DashboardSummary) -> String {
        let percent = vm.formats.wholePercent(s.plannedPercent)
        if !s.hasBaseline { return L("Beklenen: \(percent) (takvime göre)") }
        return isForCustomer ? L("Beklenen: \(percent) (ilk plana göre)") : L("Beklenen: \(percent) (baseline'a göre)")
    }

    private func hero(_ s: DashboardSummary) -> some View {
        let state = verdict(s)
        return DashboardCard(title: L("Tamamlanma"), subtitle: L("\(vm.formats.date(s.now)) itibarıyla")) {
            VStack(alignment: .leading, spacing: 12) {
                Text(vm.formats.wholePercent(s.percent)).font(.system(size: 60, weight: .bold)).lineLimit(1)
                DashboardMeter(value: s.percent / 100, height: 12, mark: s.plannedPercent / 100)
                Text(expected(s))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Label { Text(state.text) } icon: { Image(systemName: state.icon).foregroundStyle(state.color) }
                    .font(.system(size: 13, weight: .medium))
            }
        }
    }

    private func finishTile(_ s: DashboardSummary) -> DashboardTile {
        let moved = s.finishVarianceMinutes.map { vm.formats.movedDays($0, perDay: vm.project.minutesPerDay) }
        return DashboardTile(
            icon: "flag.checkered", title: L("Bitiş"), value: vm.formats.date(s.finish),
            note: moved.map { $0.map { "\(comparedToBaseline) \($0)" } ?? (isForCustomer ? L("İlk plan ile aynı") : L("Baseline ile aynı")) } ?? L("Başlangıç: \(vm.formats.date(s.start))"),
            alert: (s.finishVarianceMinutes ?? 0) > 0 ? .warning : nil
        )
    }

    private func remainingTile(_ s: DashboardSummary) -> DashboardTile {
        let isOver = s.now > s.finish && s.percent < 100
        return DashboardTile(
            icon: "hourglass", title: L("Kalan Süre"), value: s.percent >= 100 ? L("Bitti") : isOver ? L("Süre doldu") : L("\(s.remainingDays) iş günü"),
            note: isOver ? L("Bitiş tarihi geçti, açık işler var") : L("Bitişe kadarki çalışma günleri"), alert: isOver ? .critical : nil
        )
    }

    private func tiles(_ s: DashboardSummary, isWide: Bool) -> some View {
        let late = s.counts[.late] ?? 0
        let costMoved = s.costVariance.map { abs($0) < 0.5 ? L("Baseline ile aynı") : L("Baseline'a göre \($0 > 0 ? "+" : "−")\(money(abs($0)))") }
        return grid([
            finishTile(s), remainingTile(s),
            DashboardTile(
                icon: "banknote", title: L("Toplam Maliyet"), value: money(s.cost), note: costMoved ?? L("Biten işin payı: \(money(s.earnedCost))"),
                alert: (s.costVariance ?? 0) >= 0.5 ? .warning : nil
            ),
            DashboardTile(
                icon: "checklist", title: L("Görevler"), value: "\(s.taskCount)",
                note: s.milestoneCount == 0 ? L("Kilometre taşı yok") : L("ve \(s.milestoneCount) kilometre taşı")
            ),
            DashboardTile(
                icon: "clock.badge.exclamationmark", title: L("Geciken"), value: "\(late)",
                note: late == 0 ? L("Bitiş tarihi geçen iş yok") : L("Bitiş tarihi geçti, tamamlanmadı"), alert: late > 0 ? .critical : nil
            ),
            DashboardTile(
                icon: "flame", title: L("Açık Kritik İş"), value: "\(s.openCriticalCount)",
                note: s.openCriticalCount == 0 ? L("Kritik yolda açık iş yok") : L("Gecikirse bitiş tarihi kayar")
            )
        ], columns: isWide ? 3 : 2)
    }

    private func grid(_ all: [DashboardTile], columns: Int) -> some View {
        Grid(horizontalSpacing: Self.spacing, verticalSpacing: Self.spacing) {
            ForEach(Array(stride(from: 0, to: all.count, by: columns)), id: \.self) { from in
                GridRow { ForEach(from..<from + columns, id: \.self) { all[$0] } }
            }
        }
    }

    // MARK: Cards

    private func statusCard(_ s: DashboardSummary) -> some View {
        let total = max(1, s.counts.values.reduce(0, +))
        let shown = DashboardSummary.Status.allCases.filter { (s.counts[$0] ?? 0) > 0 }
        return DashboardCard(title: L("Görev Durumu"), subtitle: L("Kilometre taşları dahil, özet görevler hariç")) {
            GeometryReader { geo in
                let usable = geo.size.width - CGFloat(max(0, shown.count - 1)) * 2
                HStack(spacing: 2) {
                    ForEach(shown, id: \.self) { status in
                        status.color.frame(width: max(0, usable * CGFloat(s.counts[status] ?? 0) / CGFloat(total)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
            .frame(height: 22)
            .accessibilityHidden(true)
            VStack(spacing: 12) {
                ForEach(DashboardSummary.Status.allCases, id: \.self) { status in
                    let count = s.counts[status] ?? 0
                    HStack(spacing: 8) {
                        Image(systemName: status.icon).foregroundStyle(status.color).frame(width: 18)
                        Text(status.title)
                        Spacer()
                        Text("\(count)").fontWeight(.semibold).monospacedDigit()
                        Text(vm.formats.wholePercent(Double(count) / Double(total) * 100))
                            .foregroundStyle(.secondary).monospacedDigit().frame(width: 40, alignment: .trailing)
                    }
                    .font(.system(size: 13))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func milestoneCard(_ s: DashboardSummary, count: Int) -> some View {
        let shown = s.milestoneWindow(count)
        let hidden = s.milestones.count - shown.count
        return DashboardCard(title: L("Kilometre Taşları"), subtitle: hidden > 0 ? L("\(s.milestones.count) taştan sıradaki \(shown.count) tanesi") : nil) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(shown) { stone in
                    DashboardLink(help: L("Gantt'ta göster"), action: { vm.showTask(stone.id) }) {
                        VStack(spacing: 6) {
                            ZStack {
                                HStack(spacing: 0) {
                                    Rectangle().fill(stone.id == shown.first?.id ? .clear : DashboardColor.track)
                                    Rectangle().fill(stone.id == shown.last?.id ? .clear : DashboardColor.track)
                                }
                                .frame(height: 3)
                                .padding(.horizontal, -6)
                                Image(systemName: stone.status.icon)
                                    .font(.system(size: 22)).foregroundStyle(stone.status.color)
                                    .padding(3).background(DashboardColor.card, in: Circle())
                            }
                            Text(stone.name).font(.system(size: 12, weight: .medium)).lineLimit(2).multilineTextAlignment(.center)
                            Text("\(vm.formats.date(stone.date)) · \(stone.status == .notStarted ? L("Bekliyor") : stone.status.title)")
                                .font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 6)
        }
    }

    private func phaseCard(_ s: DashboardSummary) -> some View {
        DashboardCard(title: L("Aşamalar"), subtitle: L("Süreye göre ağırlıklı tamamlanma")) {
            if s.phases.isEmpty { note(L("Görevleri özet görevler altında topladığınızda aşamalar burada görünür.")) }
            VStack(spacing: 6) {
                ForEach(s.phases.prefix(8)) { phase in
                    DashboardLink(help: L("Gantt'ta göster"), action: { vm.showTask(phase.id) }) {
                        VStack(spacing: 6) {
                            HStack(spacing: 8) {
                                Text(phase.name).fontWeight(.medium).lineLimit(1)
                                if phase.lateTasks > 0 {
                                    Label(L("\(phase.lateTasks) geciken"), systemImage: "exclamationmark.circle.fill")
                                        .labelStyle(DashboardBadgeStyle(color: DashboardColor.critical))
                                }
                                Spacer()
                                Text("\(vm.formats.date(phase.start)) – \(vm.formats.date(phase.finish))")
                                    .font(.system(size: 11)).foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
                                Text(vm.formats.wholePercent(phase.percent)).fontWeight(.semibold).monospacedDigit().frame(width: 42, alignment: .trailing)
                            }
                            .font(.system(size: 13))
                            DashboardMeter(value: phase.percent / 100)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            more(s.phases.count - 8) { L("ve \($0) aşama daha") }
        }
    }

    private func costCard(_ s: DashboardSummary) -> some View {
        let limit = 6
        var shares = s.costShares
        if shares.count > limit {
            let tail = shares[(limit - 1)...]
            shares = shares.prefix(limit - 1) + [.init(id: "tail", name: L("Kalan \(tail.count) kalem"), cost: tail.reduce(0) { $0 + $1.cost })]
        }
        let largest = shares.map(\.cost).max() ?? 1
        return DashboardCard(title: L("Maliyet Dağılımı"), subtitle: s.sharesAreByResource ? L("Kaynaklara göre") : L("Aşamalara göre")) {
            if shares.isEmpty { note(L("Kaynak ücretleri veya sabit maliyet girildiğinde dağılım burada görünür.")) }
            VStack(spacing: 14) {
                ForEach(shares) { share in
                    VStack(spacing: 6) {
                        HStack {
                            Text(share.name).fontWeight(.medium).lineLimit(1)
                            Spacer()
                            Text(money(share.cost)).fontWeight(.semibold).monospacedDigit()
                            Text(vm.formats.wholePercent(share.cost / max(1, s.cost) * 100))
                                .foregroundStyle(.secondary).monospacedDigit().frame(width: 42, alignment: .trailing)
                        }
                        .font(.system(size: 13))
                        GeometryReader { geo in
                            UnevenRoundedRectangle(bottomTrailingRadius: 4, topTrailingRadius: 4)
                                .fill(DashboardColor.series)
                                .frame(width: max(2, geo.size.width * share.cost / largest))
                        }
                        .frame(height: 8)
                        .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func workloadCard(_ s: DashboardSummary) -> some View {
        let largest = s.workloads.map(\.totalMinutes).max() ?? 1
        let hours = { (minutes: Double) in vm.formats.number((minutes / 60).rounded()) }
        return DashboardCard(title: L("Kaynak İş Yükü"), subtitle: L("Atanan çalışma saatleri")) {
            if s.workloads.isEmpty {
                note(L("Görevlere işgücü atandığında iş yükü burada görünür."))
            } else {
                HStack(spacing: 14) {
                    swatch(L("Tamamlanan"), DashboardColor.series)
                    swatch(L("Kalan"), DashboardColor.seriesSoft)
                }
                .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            VStack(spacing: 14) {
                ForEach(s.workloads.prefix(8)) { load in
                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            Text(load.name).fontWeight(.medium).lineLimit(1)
                            if vm.overloads.contains(where: { $0.resourceId == load.id }) {
                                Label(L("Çakışma var"), systemImage: "exclamationmark.triangle.fill")
                                    .labelStyle(DashboardBadgeStyle(color: DashboardColor.warning))
                            }
                            Spacer()
                            Text(L("\(hours(load.doneMinutes)) / \(hours(load.totalMinutes)) sa")).fontWeight(.semibold).monospacedDigit()
                        }
                        .font(.system(size: 13))
                        GeometryReader { geo in
                            let full = geo.size.width * load.totalMinutes / largest
                            let done = full * load.doneMinutes / load.totalMinutes
                            HStack(spacing: done > 0 && done < full ? 2 : 0) {
                                DashboardColor.series.frame(width: done)
                                DashboardColor.seriesSoft.frame(width: max(0, full - done - (done > 0 && done < full ? 2 : 0)))
                            }
                            .clipShape(UnevenRoundedRectangle(bottomTrailingRadius: 4, topTrailingRadius: 4))
                        }
                        .frame(height: 10)
                        .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            more(s.workloads.count - 8) { L("ve \($0) kaynak daha") }
        }
    }

    private func attentionCard(_ s: DashboardSummary) -> some View {
        let late = s.lateTasks.map { task in
            Attention(
                id: task.id, icon: task.isStartMissed ? "clock.fill" : "exclamationmark.circle.fill",
                color: task.isStartMissed ? DashboardColor.warning : DashboardColor.critical, title: task.name,
                text: task.isStartMissed ? L("\(task.days) iş günü önce başlamalıydı")
                    : task.days > 0 ? L("\(task.days) iş günü gecikti") : L("Bitiş tarihi geçti")
            ) { vm.showTask(task.id) }
        }
        let overloads = vm.overloads.map { overload in
            Attention(
                id: overload.id, icon: "exclamationmark.triangle.fill", color: DashboardColor.warning,
                title: vm.resources.first { $0.id == overload.resourceId }?.name ?? L("Kaynak"), text: vm.describe(overload)
            ) { vm.showTasks(of: overload) }
        }
        let all = late + overloads
        return DashboardCard(title: L("Dikkat Gerektirenler"), subtitle: all.isEmpty ? nil : L("Gantt'ta görmek için tıklayın")) {
            if all.isEmpty {
                Label { Text(L("Geciken iş veya kaynak çakışması yok.")) } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(DashboardColor.good)
                }
                .font(.system(size: 13))
            }
            VStack(spacing: 4) {
                ForEach(all.prefix(7)) { item in
                    DashboardLink(help: L("Gantt'ta göster"), action: item.action) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: item.icon).foregroundStyle(item.color).frame(width: 18)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                                Text(item.text).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2)
                            }
                            Spacer(minLength: 0)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            more(all.count - 7) { L("ve \($0) uyarı daha") }
        }
    }

    // MARK: Parts

    private struct Attention: Identifiable {
        let id: String
        let icon: String
        let color: Color
        let title: String
        let text: String
        let action: () -> Void
    }

    private func swatch(_ name: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(name)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func more(_ count: Int, _ text: (Int) -> String) -> some View {
        if count > 0 { Text(text(count)).font(.system(size: 11)).foregroundStyle(.secondary) }
    }
}

/// One headline number.
struct DashboardTile: View {
    enum Alert {
        case warning, critical
        var color: Color { self == .warning ? DashboardColor.warning : DashboardColor.critical }
    }

    let icon: String
    let title: String
    let value: String
    let note: String
    var alert: Alert?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text(value).font(.system(size: 26, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
            HStack(spacing: 4) {
                if let alert { Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(alert.color) }
                Text(note).foregroundStyle(.secondary).lineLimit(2)
            }
            .font(.system(size: 11))
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 108, maxHeight: .infinity, alignment: .topLeading)
        .background(DashboardColor.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}

/// A small warning beside a name: colored icon, neutral text.
struct DashboardBadgeStyle: LabelStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.foregroundStyle(color)
            configuration.title.foregroundStyle(.secondary)
        }
        .font(.system(size: 11))
        .fixedSize()
    }
}
