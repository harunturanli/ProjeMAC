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
            Text(L("\(resource.name) – İzinler"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            VStack(alignment: .leading, spacing: 10) {
                Table(shown, selection: $selection) {
                    TableColumn(L("Ad"), value: \.name)
                    TableColumn(L("Tarih")) { Text(SpecialDayDraft.dates($0, vm.formats)).monospacedDigit() }.width(AppLanguage.current == .english ? 190 : 165)
                    TableColumn(L("Tür")) { Text(SpecialDayDraft($0).label(vm.formats, isLeave: true)) }.width(AppLanguage.current == .french ? 195 : 150)
                }
                .contextMenu(forSelectionType: String.self) { ids in
                    Button(L("Düzenle…")) { edit(ids) }.disabled(ids.count != 1)
                    Button(L("Sil")) { remove(ids) }.disabled(ids.isEmpty)
                } primaryAction: { edit($0) }
                .onDeleteCommand { remove(selection) }
                .overlay {
                    if leaves.isEmpty {
                        ContentUnavailableView(L("İzin Yok"), systemImage: "calendar", description: Text(L("Bu kaynağın çalışmayacağı günleri ekleyin.")))
                    }
                }
                HStack(spacing: 8) {
                    Button(L("İzin Ekle…")) {
                        let today = Int64(Date().timeIntervalSince1970)
                        let day = max(vm.project.startDate, today)
                        edited = SpecialDayDraft(day: day - day % 86_400, name: L("Yıllık izin"))
                    }
                    .tip(L("İzin Ekle…"), L("Kaynağın çalışmayacağı günleri ekler"))
                    Button(L("Düzenle…")) { edit(selection) }.disabled(selection.count != 1)
                        .tip(L("Düzenle…"), L("Listede seçili günü değiştirir"))
                    Button(L("Sil")) { remove(selection) }.disabled(selection.isEmpty)
                        .tip(L("Sil"), L("Listede seçili günleri siler"))
                }
                Text(L("Bu günlere denk gelen görevler uyarılır. \"Kaynakları Dengele\" onları izin sonrasına erteler."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
            Divider()
            HStack {
                Spacer()
                Button(L("Vazgeç"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Kaydet")) {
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
