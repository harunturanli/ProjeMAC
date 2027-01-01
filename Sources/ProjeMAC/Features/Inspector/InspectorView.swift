import ProjeMACCore
import SwiftUI

struct InspectorView: View {
    @ObservedObject var vm: ProjectViewModel

    private let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        f.locale = AppLanguage.current.locale
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(vm.selectedTask.map { "\($0.wbsCode) \($0.name)" } ?? L("Görev Detayı"), systemImage: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                Button { vm.inspectorOpen = false } label: {
                    Image(systemName: "xmark").font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("Paneli Kapat"))
                .tip(L("Paneli Kapat") + " (⌘I)")
            }
            .padding(.horizontal, 12)
            .frame(height: GanttTimelineHeader.height)
            .background(.ultraThinMaterial)

            Divider()

            if let task = vm.selectedTask {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if vm.selectedTaskIds.count > 1 {
                            Text(L("\(vm.selectedTaskIds.count) görev seçili. Buradaki alanlar yalnızca \(task.wbsCode) numaralı görevi değiştirir."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        card(L("Görev Adı")) {
                            CommitField(L("Görev Adı"), value: task.name) { vm.updateTaskName(id: task.id, name: $0) }
                                .id("name-\(task.id)")
                        }

                        HStack(spacing: 10) {
                            card(L("Süre")) {
                                CommitField("5g", value: durationText(task)) { vm.updateTaskDuration(id: task.id, text: $0) }
                                    .disabled(task.taskType == .summary)
                                    .id("duration-\(task.id)")
                            }
                            card(L("Öncüller")) {
                                CommitField(L("2FS+1g"), value: predecessorsText(task)) { vm.updatePredecessors(for: task.id, text: $0) }
                                    .disabled(task.taskType == .summary)
                                    .id("predecessors-\(task.id)")
                            }
                        }

                        card(L("Çizelge")) {
                            infoRow(L("Başlangıç"), dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.startDate))))
                            infoRow(L("Bitiş"), dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.endDate))))
                            infoRow(L("Toplam Bolluk"), DurationAndPredecessorParser.formatDuration(task.totalSlackMinutes, hoursPerDay: vm.project.hoursPerDay))
                            if task.isCritical {
                                Text(L("Kritik Yol"))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.red)
                                    .chipBackground(.red)
                            }
                        }

                        card(L("Kısıt")) {
                            Picker(L("Kısıt"), selection: Binding(
                                get: { task.constraintType },
                                set: { newType in
                                    vm.updateTaskField(id: task.id) { t in
                                        // A start date used as a finish limit would conflict immediately.
                                        let kindChanged = t.constraintType.limitsFinish != newType.limitsFinish
                                        t.constraintType = newType
                                        if newType != .ASAP && newType != .ALAP && (t.constraintDate == nil || kindChanged) {
                                            t.constraintDate = newType.limitsFinish ? t.endDate : t.startDate
                                        }
                                    }
                                }
                            )) {
                                ForEach(ConstraintType.allCases, id: \.self) { c in
                                    Text("\(c.title) (\(c.rawValue))").tag(c)
                                }
                            }
                            .labelsHidden()
                            .fixedSize()

                            if task.constraintType != .ASAP && task.constraintType != .ALAP {
                                DatePicker(
                                    L("Kısıt Tarihi"),
                                    selection: Binding(
                                        get: { Date(timeIntervalSince1970: TimeInterval(task.constraintDate ?? task.startDate)) },
                                        set: { d in
                                            vm.updateTaskField(id: task.id) { $0.constraintDate = Int64(d.timeIntervalSince1970) }
                                        }
                                    ),
                                    displayedComponents: [.date]
                                )
                                .environment(\.timeZone, TimeZone(secondsFromGMT: 0) ?? .current)
                                .font(.caption)
                            }
                        }

                        if task.taskType != .summary {
                            card(L("Kaynak Atamaları")) {
                                ForEach(vm.assignments.filter { $0.taskId == task.id }) { asg in
                                    if let res = vm.resources.first(where: { $0.id == asg.resourceId }) {
                                        let isWork = res.resourceType == .work
                                        HStack(spacing: 5) {
                                            Text(res.name).font(.caption).lineLimit(1)
                                            Spacer(minLength: 4)
                                            CommitField(L("Miktar"), value: NumberText.format(isWork ? asg.units * 100 : asg.units)) { text in
                                                guard let v = NumberText.parse(text), v > 0, v <= 1_000_000_000 else {
                                                    vm.showToast(L("Miktar anlaşılamadı: \(text)"))
                                                    return
                                                }
                                                vm.setAssignmentUnits(id: asg.id, units: isWork ? v / 100 : v)
                                            }
                                            .textFieldStyle(.roundedBorder)
                                            .controlSize(.small)
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 52)
                                            .tip(L("Miktar"), isWork ? L("Çalışma süresinin yüzdesi") : L("Kullanılan miktar"))
                                            Text(isWork ? "%" : L("birim")).font(.caption).foregroundStyle(.secondary)
                                            Button(role: .destructive) {
                                                vm.removeAssignment(id: asg.id)
                                            } label: { Image(systemName: "xmark").font(.system(size: 8, weight: .bold)) }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel(L("Atamayı Kaldır"))
                                            .tip(L("Atamayı Kaldır"), L("Kaynağı bu görevden çıkarır"))
                                        }
                                        .id(asg.id)
                                        .chipBackground(.secondary)
                                        ForEach(vm.overloads.filter { $0.resourceId == res.id && $0.taskIds.contains(task.id) }) { overload in
                                            Text("\(overload.isLeave ? L("İzin çakışması") : L("Aşırı yük")), \(vm.describe(overload))")
                                                .font(.caption)
                                                .foregroundStyle(.red)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                                Menu(L("Kaynak Ata")) {
                                    ForEach(vm.resources) { res in
                                        Button("\(res.name) (\(CurrencyText.format(res.standardRate, currencyCode: vm.project.currencyCode))\(res.resourceType == .work ? L("/sa") : L("/birim")))") {
                                            vm.assignResource(resourceId: res.id, to: task.id, units: 1.0)
                                        }
                                    }
                                }
                                .controlSize(.small)
                                .fixedSize()
                                .disabled(vm.resources.isEmpty)
                            }
                        }

                        card(L("Maliyet")) {
                            Text(CurrencyText.format(task.fixedCost + task.calculatedCost, currencyCode: vm.project.currencyCode))
                            HStack {
                                Text(L("Sabit Maliyet")).font(.caption).foregroundStyle(.secondary)
                                CommitField("0", value: NumberText.format(task.fixedCost)) { vm.updateFixedCost(id: task.id, text: $0) }
                                    .textFieldStyle(.roundedBorder)
                                    .multilineTextAlignment(.trailing)
                                    .id("cost-\(task.id)")
                            }
                        }

                        card(L("İlerleme")) {
                            HStack {
                                Slider(
                                    value: Binding(
                                        get: { task.percentComplete },
                                        set: { vm.setPercentComplete(id: task.id, percent: ($0 / 5).rounded() * 5) }
                                    ),
                                    in: 0...100
                                )
                                .controlSize(.small)
                                .disabled(task.taskType == .summary)
                                Text("\(NumberText.format(task.percentComplete))%")
                                    .monospacedDigit()
                                    .frame(width: 42, alignment: .trailing)
                            }
                        }

                        card(L("Notlar")) {
                            CommitEditor(value: task.notes ?? "") { text in
                                vm.updateTaskField(id: task.id) { $0.notes = text.isEmpty ? nil : text }
                            }
                                .id("notes-\(task.id)")
                                .font(.system(size: 12))
                                .scrollContentBackground(.hidden)
                                .scrollIndicators(.never)
                                .frame(height: 70)
                        }
                    }
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(10)
                }
            } else {
                VStack {
                    Spacer()
                    Text(L("Düzenlemek için bir görev seçin."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
        .frame(width: 264)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func durationText(_ task: TaskItem) -> String {
        DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: vm.project.hoursPerDay)
    }

    private func predecessorsText(_ task: TaskItem) -> String {
        DurationAndPredecessorParser.formatPredecessors(
            for: task.id, dependencies: vm.dependencies, rowNumberByTaskId: vm.rowNumberMap(), hoursPerDay: vm.project.hoursPerDay
        )
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            content()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.secondary.opacity(0.16)))
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.medium))
        }
    }
}

private extension View {
    func chipBackground(_ color: Color) -> some View {
        padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 5))
    }
}
