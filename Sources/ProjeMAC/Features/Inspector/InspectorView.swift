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
                Label("Görev Detayı", systemImage: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Button { vm.inspectorOpen = false } label: {
                    Image(systemName: "xmark").font(.system(size: 11))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(.ultraThinMaterial)

            Divider()

            if let task = vm.selectedTask {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        // General
                        GroupBox("Genel") {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Görev Adı (\(task.wbsCode))").font(.caption).foregroundStyle(.secondary)
                                TextField("Görev Adı", text: $nameDraft)
                                    .textFieldStyle(.roundedBorder)
                                    .onSubmit { vm.updateTaskName(id: task.id, name: nameDraft) }

                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Süre").font(.caption).foregroundStyle(.secondary)
                                        TextField("5g", text: $durationDraft)
                                            .textFieldStyle(.roundedBorder)
                                            .disabled(task.taskType == .summary)
                                            .onSubmit { vm.updateTaskDuration(id: task.id, text: durationDraft) }
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Öncüller").font(.caption).foregroundStyle(.secondary)
                                        TextField("2FS+1g", text: $predsDraft)
                                            .textFieldStyle(.roundedBorder)
                                            .disabled(task.taskType == .summary)
                                            .onSubmit { vm.updatePredecessors(for: task.id, text: predsDraft) }
                                    }
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text("İlerleme").font(.caption).foregroundStyle(.secondary)
                                        Spacer()
                                        Text("%\(Int(task.percentComplete))").font(.caption.monospacedDigit())
                                    }
                                    Slider(
                                        value: Binding(
                                            get: { task.percentComplete },
                                            set: { vm.setPercentComplete(id: task.id, percent: $0.rounded()) }
                                        ),
                                        in: 0...100,
                                        step: 5
                                    )
                                    .disabled(task.taskType == .summary)
                                }
                            }
                            .padding(6)
                        }

                        // Schedule & CPM
                        GroupBox("Çizelgeleme & Kısıtlar") {
                            VStack(alignment: .leading, spacing: 8) {
                                infoRow("Başlangıç", dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.startDate))))
                                infoRow("Bitiş", dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(task.endDate))))
                                infoRow("Toplam Bolluk", DurationAndPredecessorParser.formatDuration(task.totalSlackMinutes))
                                infoRow("Kritik Yol", task.isCritical ? "Evet (Kritik)" : "Hayır")

                                Divider()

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
                                .font(.caption)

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
                            .padding(6)
                        }

                        // Resource Assignments
                        if task.taskType != .summary {
                            GroupBox("Kaynak Atamaları") {
                                VStack(alignment: .leading, spacing: 6) {
                                    let taskAsgs = vm.assignments.filter { $0.taskId == task.id }
                                    ForEach(taskAsgs) { asg in
                                        if let res = vm.resources.first(where: { $0.id == asg.resourceId }) {
                                            HStack {
                                                Text(res.name).font(.caption)
                                                Spacer()
                                                Text("\(Int(asg.units * 100))%").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                                                Button(role: .destructive) {
                                                    vm.removeAssignment(id: asg.id)
                                                } label: { Image(systemName: "minus.circle").font(.caption) }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                    Menu("+ Kaynak Ata") {
                                        ForEach(vm.resources) { res in
                                            Button("\(res.name) (\(String(format: "%.0f", res.standardRate)) \(vm.project.currencyCode)/s)") {
                                                vm.assignResource(resourceId: res.id, to: task.id, units: 1.0)
                                            }
                                        }
                                    }
                                    .controlSize(.small)
                                }
                                .padding(6)
                            }
                        }

                        // Cost & Notes
                        GroupBox("Maliyet & Notlar") {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Sabit Maliyet (\(vm.project.currencyCode))").font(.caption).foregroundStyle(.secondary)
                                    TextField("0", text: $fixedCostDraft)
                                        .textFieldStyle(.roundedBorder)
                                        .onSubmit {
                                            if let val = Double(fixedCostDraft.replacingOccurrences(of: ",", with: ".")) {
                                                vm.updateTaskField(id: task.id) { $0.fixedCost = max(0, val) }
                                            }
                                        }
                                }
                                Text("Notlar").font(.caption).foregroundStyle(.secondary)
                                TextEditor(text: $notesDraft)
                                    .font(.system(size: 11.5))
                                    .frame(height: 80)
                                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.secondary.opacity(0.25)))
                                    .onChange(of: notesDraft) { _, newVal in
                                        if (task.notes ?? "") != newVal {
                                            vm.updateTaskField(id: task.id) { $0.notes = newVal }
                                        }
                                    }
                            }
                            .padding(6)
                        }
                    }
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
        .frame(width: 280)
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

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.medium))
        }
    }
}
