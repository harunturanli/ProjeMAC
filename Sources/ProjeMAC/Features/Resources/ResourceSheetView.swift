import ProjeMACCore
import SwiftUI

struct ResourceSheetView: View {
    @ObservedObject var vm: ProjectViewModel
    @State private var newName = ""
    @State private var newType: ResourceType = .work
    @State private var newRate = ""
    @State private var newCostPerUse = "0"
    @State private var newMaxUnits = "100"
    @State private var onLeave: ResourceItem?
    /// Below this the names have no room; then the sheet scrolls sideways
    private static let minWidth: CGFloat = 980

    private var totalProjectCost: Double {
        vm.tasks.filter { $0.outlineLevel == 0 }.reduce(0.0) { $0 + $1.fixedCost + $1.calculatedCost }
    }

    private var leaveWidth: CGFloat { AppLanguage.current == .turkish ? 58 : 88 }

    private func money(_ amount: Double) -> String { vm.formats.money(amount, currencyCode: vm.project.currencyCode) }

    /// Nil and a message when the text is not a number of at least `minimum`.
    private func number(_ text: String, _ field: String, above minimum: Double = -0.001) -> Double? {
        if let value = vm.formats.parseNumber(text), value > minimum { return value }
        vm.showToast(L("\(field) anlaşılamadı: \(text)"))
        return nil
    }

    private func add() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty,
              let rate = newRate.isEmpty ? 0 : number(newRate, L("Ücret")),
              let perUse = newCostPerUse.isEmpty ? 0 : number(newCostPerUse, L("Kullanım başı ücret")),
              let capacity = newType == .work ? number(newMaxUnits, L("Kapasite"), above: 0) : 100 else { return }
        vm.addResource(name: name, type: newType, standardRate: rate, costPerUse: perUse, maxUnits: capacity / 100)
        newName = ""
    }

    var body: some View {
        GeometryReader { space in
            ScrollView(.horizontal) {
                content.frame(width: max(space.size.width, Self.minWidth), height: space.size.height)
            }
        }
        .sheet(item: $onLeave) { ResourceLeaveView(vm: vm, resource: $0) }
    }

    private var content: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TextField(L("Kaynak Adı (ör. Kıdemli Mühendis)"), text: $newName)
                    .frame(minWidth: 180)
                    .onSubmit(add)
                typePicker($newType).frame(width: 96)
                TextField(L("Ücret"), text: $newRate)
                    .tip(L("Ücret"), L("Saat veya birim başına ücret"))
                    .frame(width: 96)
                TextField(L("Kullanım Başına"), text: $newCostPerUse)
                    .tip(L("Kullanım Başına"), L("Her atamada bir kez eklenen ücret"))
                    .frame(width: 96)
                TextField(L("Maks %"), text: $newMaxUnits)
                    .tip(L("Maks %"), L("Kapasite: bir kişi 100, üç kişilik ekip 300"))
                    .frame(width: 64)
                    .disabled(newType != .work)
                Button(L("Kaynak Ekle"), action: add)
                    .buttonStyle(.borderedProminent)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .tip(L("Kaynak Ekle"), L("Soldaki bilgilerle listeye yeni kaynak ekler"))

                Spacer()

                Text(L("Toplam Proje Maliyeti: \(money(totalProjectCost))"))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.tint)
            }
            .textFieldStyle(.roundedBorder)
            .padding(10)
            .background(.ultraThinMaterial)

            Divider()

            // Not a List, see RowList
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        Text(L("Kaynak Adı")).frame(maxWidth: .infinity, alignment: .leading)
                        Text(L("Tür")).frame(width: 92, alignment: .leading)
                        Text(L("Kapasite %")).frame(width: 70, alignment: .trailing)
                        Text(L("Ücret (\(vm.project.currencyCode))")).frame(width: 120, alignment: .trailing)
                        Text(L("Kullanım Başı")).frame(width: 84, alignment: .trailing)
                        Text(L("İzin")).frame(width: leaveWidth)
                        Text(L("Atama")).frame(width: 44, alignment: .trailing)
                        Text(L("Çalışma")).frame(width: 62, alignment: .trailing)
                        Text(L("Maliyet")).frame(width: 84, alignment: .trailing)
                        Text("").frame(width: 20)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 5)

                    ForEach(vm.resources) { resource in
                        Divider()
                        row(resource).padding(.vertical, 3)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .background(Color(nsColor: .controlBackgroundColor))
            .overlay {
                if vm.resources.isEmpty {
                    ContentUnavailableView(
                        L("Kaynak Yok"), systemImage: "person.2", description: Text(L("Yukarıdan bir kişi, malzeme veya maliyet kalemi ekleyin."))
                    )
                }
            }
        }
    }

    private func typePicker(_ type: Binding<ResourceType>) -> some View {
        Picker(L("Tür"), selection: type) {
            Text(L("İşgücü")).tag(ResourceType.work)
            Text(L("Malzeme")).tag(ResourceType.material)
            Text(L("Maliyet")).tag(ResourceType.cost)
        }
        .labelsHidden()
    }

    private func row(_ res: ResourceItem) -> some View {
        let assigned = vm.assignments.filter { $0.resourceId == res.id }
        let overloads = vm.overloads.filter { $0.resourceId == res.id }
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                CommitField(L("Ad"), value: res.name) { text in vm.updateResource(id: res.id) { $0.name = text } }
                    .fontWeight(.medium)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity)
                typePicker(Binding(get: { res.resourceType }, set: { type in vm.updateResource(id: res.id) { $0.resourceType = type } }))
                    .controlSize(.small)
                    .frame(width: 92)
                Group {
                    if res.resourceType == .work {
                        CommitField(L("Kapasite"), value: vm.formats.number(res.maxUnits * 100)) { text in
                            if let v = number(text, L("Kapasite"), above: 0) { vm.updateResource(id: res.id) { $0.maxUnits = v / 100 } }
                        }
                        .foregroundStyle(overloads.isEmpty ? Color.primary : .red)
                    } else {
                        Text("–").foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .frame(width: 70)
                HStack(spacing: 3) {
                    CommitField(L("Ücret"), value: vm.formats.number(res.standardRate)) { text in
                        if let v = number(text, L("Ücret")) { vm.updateResource(id: res.id) { $0.standardRate = v } }
                    }
                    Text(res.resourceType == .work ? L("/sa") : L("/birim"))
                        .font(.caption).foregroundStyle(.secondary).frame(width: 32, alignment: .leading)
                }
                .frame(width: 120)
                CommitField(L("Kullanım başı"), value: vm.formats.number(res.costPerUse)) { text in
                    if let v = number(text, L("Kullanım başı ücret")) { vm.updateResource(id: res.id) { $0.costPerUse = v } }
                }
                .frame(width: 84)
                Group {
                    if res.resourceType == .work {
                        let count = vm.leaves(of: res.id).count
                        Button { onLeave = res } label: {
                            Label(count == 0 ? L("Ekle") : "\(count)", systemImage: "calendar").font(.caption)
                        }
                        .buttonStyle(.link)
                        .tip(L("İzin günlerini düzenle"), L("Kaynağın çalışmayacağı günleri ekler"))
                    } else {
                        Text("–").foregroundStyle(.secondary)
                    }
                }
                .frame(width: leaveWidth)
                Text("\(assigned.count)").frame(width: 44, alignment: .trailing)
                Text(res.resourceType == .work ? L("\(vm.formats.number(Double(assigned.reduce(0) { $0 + $1.workMinutes }) / 60)) sa") : "–")
                    .frame(width: 62, alignment: .trailing)
                Text(money(assigned.reduce(0) { $0 + $1.plannedCost })).frame(width: 84, alignment: .trailing)
                Button(role: .destructive) { vm.deleteResource(id: res.id) } label: { Image(systemName: "trash").font(.caption) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L("Kaynağı Sil"))
                    .tip(L("Kaynağı Sil"), L("Kaynağı ve görevlerdeki atamalarını siler"))
                    .frame(width: 20)
            }
            .multilineTextAlignment(.trailing)
            .monospacedDigit()

            ForEach(overloads) { overload in
                HStack(spacing: 6) {
                    Label(vm.describe(overload), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .lineLimit(1)
                    Button(L("Görevleri Göster")) { vm.showTasks(of: overload) }
                        .buttonStyle(.link)
                        .tip(L("Görevleri Göster"), L("Aşırı yüke yol açan görevleri Gantt'ta seçer"))
                }
                .font(.caption)
                .padding(.leading, 6)
            }
        }
        .padding(.vertical, 2)
    }
}
