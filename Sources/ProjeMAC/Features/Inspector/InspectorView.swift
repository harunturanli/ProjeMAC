import ProjeMACCore
import SwiftUI

struct InspectorView: View {
    @ObservedObject var vm: ProjectViewModel
    @State private var nameDraft = ""
    @State private var durationDraft = ""
    @State private var predsDraft = ""
    @State private var notesDraft = ""
    @State private var fixedCostDraft = ""

    private let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        f.locale = Locale(identifier: "tr_TR")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(vm.selectedTask.map { "\($0.wbsCode) \($0.name)" } ?? "Görev Detayı", systemImage: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                Button { vm.inspectorOpen = false } label: {
                    Image(systemName: "xmark").font(.system(size: 11))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .frame(height: GanttTimelineHeader.height)
            .background(.ultraThinMaterial)

            Divider()

            if let task = vm.selectedTask {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if vm.selectedTaskIds.count > 1 {
                            Text("\(vm.selectedTaskIds.count) görev seçili. Buradaki alanlar yalnızca \(task.wbsCode) numaralı görevi değiştirir.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        card("Görev Adı") {
                            TextField("Görev Adı", text: $nameDraft)
                                .onSubmit { vm.updateTaskName(id: task.id, name: nameDraft) }
                        }

                        HStack(spacing: 10) {
                            card("Süre") {
                                TextField("5g", text: $durationDraft)
                                    .disabled(task.taskType == .summary)
                                    .onSubmit { vm.updateTaskDuration(id: task.id, text: durationDraft) }
                            }
                            card("Öncüller") {
                                TextField("2FS+1g", text: $predsDraft)
                                    .disabled(task.taskType == .summary)
                                    .onSubmit { vm.updatePredecessors(for: task.id, text: predsDraft) }
                            }
                        }

                        card("Çizelge") {
                            infoRow("Başlangıç", dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.startDate))))
                            infoRow("Bitiş", dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.endDate))))
                            infoRow("Toplam Bolluk", DurationAndPredecessorParser.formatDuration(task.totalSlackMinutes))
                            if task.isCritical {
                                Text("Kritik Yol")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.red)
                                    .chipBackground(.red)
                            }
                        }

                        card("Kısıt") {
                            Picker("Kısıt", selection: Binding(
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
                                    Text(c.rawValue).tag(c)
                                }
                            }
                            .labelsHidden()
                            .fixedSize()

                            if task.constraintType != .ASAP && task.constraintType != .ALAP {
                                DatePicker(
                                    "Kısıt Tarihi",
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
                            card("Kaynak Atamaları") {
                                ForEach(vm.assignments.filter { $0.taskId == task.id }) { asg in
                                    if let res = vm.resources.first(where: { $0.id == asg.resourceId }) {
                                        let isWork = res.resourceType == .work
                                        HStack(spacing: 5) {
                                            Text(res.name).font(.caption).lineLimit(1)
                                            Spacer(minLength: 4)
                                            CommitField("Miktar", value: NumberText.format(isWork ? asg.units * 100 : asg.units)) { text in
                                                guard let v = NumberText.parse(text), v > 0 else {
                                                    vm.showToast("Miktar anlaşılamadı: \(text)")
                                                    return
                                                }
                                                vm.setAssignmentUnits(id: asg.id, units: isWork ? v / 100 : v)
                                            }
                                            .textFieldStyle(.roundedBorder)
                                            .controlSize(.small)
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 52)
                                            .help(isWork ? "Çalışma süresinin yüzdesi" : "Kullanılan miktar")
                                            Text(isWork ? "%" : "birim").font(.caption).foregroundStyle(.secondary)
                                            Button(role: .destructive) {
                                                vm.removeAssignment(id: asg.id)
                                            } label: { Image(systemName: "xmark").font(.system(size: 8, weight: .bold)) }
                                            .buttonStyle(.plain)
                                            .help("Atamayı Kaldır")
                                        }
                                        .id(asg.id)
                                        .chipBackground(.secondary)
                                        ForEach(vm.overloads.filter { $0.resourceId == res.id && $0.taskIds.contains(task.id) }) { overload in
                                            Text("\(overload.isLeave ? "İzin çakışması" : "Aşırı yük"), \(vm.describe(overload))")
                                                .font(.caption)
                                                .foregroundStyle(.red)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                                Menu("Kaynak Ata") {
                                    ForEach(vm.resources) { res in
                                        Button("\(res.name) (\(CurrencyText.format(res.standardRate, currencyCode: vm.project.currencyCode))/\(res.resourceType == .work ? "s" : "birim"))") {
                                            vm.assignResource(resourceId: res.id, to: task.id, units: 1.0)
                                        }
                                    }
                                }
                                .controlSize(.small)
                                .fixedSize()
                                .disabled(vm.resources.isEmpty)
                            }
                        }

                        card("Maliyet") {
                            Text(CurrencyText.format(task.fixedCost + task.calculatedCost, currencyCode: vm.project.currencyCode))
                            HStack {
                                Text("Sabit Maliyet").font(.caption).foregroundStyle(.secondary)
                                TextField("0", text: $fixedCostDraft)
                                    .textFieldStyle(.roundedBorder)
                                    .multilineTextAlignment(.trailing)
                                    .onSubmit {
                                        if let val = NumberText.parse(fixedCostDraft) {
                                            vm.updateTaskField(id: task.id) { $0.fixedCost = max(0, val) }
                                        }
                                    }
                            }
                        }

                        card("İlerleme") {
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
                                Text("\(Int(task.percentComplete))%")
                                    .monospacedDigit()
                                    .frame(width: 42, alignment: .trailing)
                            }
                        }

                        card("Notlar") {
                            TextEditor(text: $notesDraft)
                                .font(.system(size: 12))
                                .scrollContentBackground(.hidden)
                                .scrollIndicators(.never)
                                .frame(height: 70)
                                .onChange(of: notesDraft) { _, newVal in
                                    if (task.notes ?? "") != newVal {
                                        vm.updateTaskField(id: task.id) { $0.notes = newVal }
                                    }
                                }
                        }
                    }
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(10)
                }
                .onAppear { syncDrafts(from: task) }
                .onChange(of: vm.selectedTaskId) { _, _ in
                    if let t = vm.selectedTask { syncDrafts(from: t) }
                }
                .onChange(of: currentValues(of: task)) { old, new in
                    // Undo, table edits etc. change the task from outside; update only those fields so
                    // text being typed into another field is kept.
                    guard old.taskId == new.taskId else { return }
                    if old.name != new.name { nameDraft = new.name }
                    if old.duration != new.duration { durationDraft = new.duration }
                    if old.predecessors != new.predecessors { predsDraft = new.predecessors }
                    if old.notes != new.notes { notesDraft = new.notes }
                    if old.fixedCost != new.fixedCost { fixedCostDraft = new.fixedCost }
                }
            } else {
                VStack {
                    Spacer()
                    Text("Düzenlemek için bir görev seçin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
        .frame(width: 264)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private struct FieldValues: Equatable {
        let taskId: String
        let name: String
        let duration: String
        let predecessors: String
        let notes: String
        let fixedCost: String
    }

    private func currentValues(of task: TaskItem) -> FieldValues {
        FieldValues(
            taskId: task.id,
            name: task.name,
            duration: DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: vm.project.hoursPerDay),
            predecessors: DurationAndPredecessorParser.formatPredecessors(
                for: task.id,
                dependencies: vm.dependencies,
                rowNumberByTaskId: vm.rowNumberMap(),
                hoursPerDay: vm.project.hoursPerDay
            ),
            notes: task.notes ?? "",
            fixedCost: task.fixedCost > 0 ? String(format: "%.0f", task.fixedCost) : "0"
        )
    }

    private func syncDrafts(from task: TaskItem) {
        let values = currentValues(of: task)
        nameDraft = values.name
        durationDraft = values.duration
        predsDraft = values.predecessors
        notesDraft = values.notes
        fixedCostDraft = values.fixedCost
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
