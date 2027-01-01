import ProjeMACCore
import SwiftUI

/// Sheet for the days off of one resource. Nothing changes until "Kaydet" is pressed.
struct ResourceLeaveView: View {
    @ObservedObject var vm: ProjectViewModel
    let resource: ResourceItem
    @Environment(\.dismiss) private var dismiss
    @State private var leaves: [CalendarException]
    @State private var selection: Set<String> = []
    @State private var edited: SpecialDayDraft?

    init(vm: ProjectViewModel, resource: ResourceItem) {
        self.vm = vm
        self.resource = resource
        _leaves = State(initialValue: vm.leaves(of: resource.id))
    }

    private var shown: [CalendarException] { leaves.sorted { ($0.startDate, $0.name) < ($1.startDate, $1.name) } }

    var body: some View {
        VStack(spacing: 0) {
            Text("\(resource.name) – İzinler")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            VStack(alignment: .leading, spacing: 10) {
                Table(shown, selection: $selection) {
                    TableColumn("Ad", value: \.name)
                    TableColumn("Tarih") { Text(SpecialDayDraft.dates($0)).monospacedDigit() }.width(165)
                    TableColumn("Tür") { Text(SpecialDayDraft($0).label(isLeave: true)) }.width(150)
                }
                .contextMenu(forSelectionType: String.self) { ids in
                    Button("Düzenle…") { edit(ids) }.disabled(ids.count != 1)
                    Button("Sil") { remove(ids) }.disabled(ids.isEmpty)
                } primaryAction: { edit($0) }
                .onDeleteCommand { remove(selection) }
                .overlay {
                    if leaves.isEmpty {
                        ContentUnavailableView("İzin Yok", systemImage: "calendar", description: Text("Bu kaynağın çalışmayacağı günleri ekleyin."))
                    }
                }
                HStack(spacing: 8) {
                    Button("İzin Ekle…") {
                        let today = Int64(Date().timeIntervalSince1970)
                        let day = max(vm.project.startDate, today)
                        edited = SpecialDayDraft(day: day - day % 86_400, name: "Yıllık izin")
                    }
                    Button("Düzenle…") { edit(selection) }.disabled(selection.count != 1)
                    Button("Sil") { remove(selection) }.disabled(selection.isEmpty)
                }
                Text("Bu günlere denk gelen görevler uyarılır. \"Kaynakları Dengele\" onları izin sonrasına erteler.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
            Divider()
            HStack {
                Spacer()
                Button("Vazgeç", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Kaydet") {
                    vm.updateLeaves(of: resource.id, leaves)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 560, height: 400)
        .sheet(item: $edited) { draft in
            SpecialDayEditor(draft: draft, isNew: !leaves.contains { $0.id == draft.id }, isLeave: true) { done in
                let leave = done.exception(calendarId: resource.calendarId ?? "")
                if let i = leaves.firstIndex(where: { $0.id == leave.id }) { leaves[i] = leave } else { leaves.append(leave) }
                selection = [leave.id]
            }
        }
    }

    private func edit(_ ids: Set<String>) {
        guard ids.count == 1, let leave = leaves.first(where: { ids.contains($0.id) }) else { return }
        edited = SpecialDayDraft(leave)
    }

    private func remove(_ ids: Set<String>) {
        leaves.removeAll { ids.contains($0.id) }
        selection.subtract(ids)
    }
}
