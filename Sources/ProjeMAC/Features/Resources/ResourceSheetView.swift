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

    private var totalProjectCost: Double {
        vm.tasks.filter { $0.outlineLevel == 0 }.reduce(0.0) { $0 + $1.fixedCost + $1.calculatedCost }
    }

    private func money(_ amount: Double) -> String { CurrencyText.format(amount, currencyCode: vm.project.currencyCode) }

    /// Nil and a message when the text is not a number of at least `minimum`.
    private func number(_ text: String, _ field: String, above minimum: Double = -0.001) -> Double? {
        if let value = NumberText.parse(text), value > minimum { return value }
        vm.showToast("\(field) anlaşılamadı: \(text)")
        return nil
    }

    private func add() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty,
              let rate = newRate.isEmpty ? 0 : number(newRate, "Ücret"),
              let perUse = newCostPerUse.isEmpty ? 0 : number(newCostPerUse, "Kullanım başı ücret"),
              let capacity = newType == .work ? number(newMaxUnits, "Kapasite", above: 0) : 100 else { return }
        vm.addResource(name: name, type: newType, standardRate: rate, costPerUse: perUse, maxUnits: capacity / 100)
        newName = ""
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TextField("Kaynak Adı (ör. Kıdemli Mühendis)", text: $newName)
                    .frame(minWidth: 180)
                    .onSubmit(add)
                typePicker($newType).frame(width: 96)
                TextField("Ücret", text: $newRate)
                    .help("Saat veya birim başına ücret")
                    .frame(width: 96)
                TextField("Kullanım Başına", text: $newCostPerUse)
                    .help("Her atamada bir kez eklenen ücret")
                    .frame(width: 96)
                TextField("Maks %", text: $newMaxUnits)
                    .help("Kapasite: bir kişi 100, üç kişilik ekip 300")
                    .frame(width: 64)
                    .disabled(newType != .work)
                Button("Kaynak Ekle", action: add)
                    .buttonStyle(.borderedProminent)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)

                Spacer()

                Text("Toplam Proje Maliyeti: \(money(totalProjectCost))")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.tint)
            }
            .textFieldStyle(.roundedBorder)
            .padding(10)
            .background(.ultraThinMaterial)

            Divider()

            List {
                HStack(spacing: 10) {
                    Text("Kaynak Adı").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Tür").frame(width: 92, alignment: .leading)
                    Text("Kapasite %").frame(width: 70, alignment: .trailing)
                    Text("Ücret (\(vm.project.currencyCode))").frame(width: 120, alignment: .trailing)
                    Text("Kullanım Başı").frame(width: 84, alignment: .trailing)
                    Text("İzin").frame(width: 58)
                    Text("Atama").frame(width: 44, alignment: .trailing)
                    Text("Çalışma").frame(width: 62, alignment: .trailing)
                    Text("Maliyet").frame(width: 84, alignment: .trailing)
                    Text("").frame(width: 20)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

                ForEach(vm.resources) { row($0) }
            }
            .overlay {
                if vm.resources.isEmpty {
                    ContentUnavailableView(
                        "Kaynak Yok", systemImage: "person.2", description: Text("Yukarıdan bir kişi, malzeme veya maliyet kalemi ekleyin.")
                    )
                }
            }
        }
        .sheet(item: $onLeave) { ResourceLeaveView(vm: vm, resource: $0) }
    }

    private func typePicker(_ type: Binding<ResourceType>) -> some View {
        Picker("Tür", selection: type) {
            Text("İşgücü").tag(ResourceType.work)
            Text("Malzeme").tag(ResourceType.material)
            Text("Maliyet").tag(ResourceType.cost)
        }
        .labelsHidden()
    }

    private func row(_ res: ResourceItem) -> some View {
        let assigned = vm.assignments.filter { $0.resourceId == res.id }
        let overloads = vm.overloads.filter { $0.resourceId == res.id }
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                CommitField("Ad", value: res.name) { text in vm.updateResource(id: res.id) { $0.name = text } }
                    .fontWeight(.medium)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity)
                typePicker(Binding(get: { res.resourceType }, set: { type in vm.updateResource(id: res.id) { $0.resourceType = type } }))
                    .controlSize(.small)
                    .frame(width: 92)
                Group {
                    if res.resourceType == .work {
                        CommitField("Kapasite", value: NumberText.format(res.maxUnits * 100)) { text in
                            if let v = number(text, "Kapasite", above: 0) { vm.updateResource(id: res.id) { $0.maxUnits = v / 100 } }
                        }
                        .foregroundStyle(overloads.isEmpty ? Color.primary : .red)
                    } else {
                        Text("–").foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .frame(width: 70)
                HStack(spacing: 3) {
                    CommitField("Ücret", value: NumberText.format(res.standardRate)) { text in
                        if let v = number(text, "Ücret") { vm.updateResource(id: res.id) { $0.standardRate = v } }
                    }
                    Text(res.resourceType == .work ? "/sa" : "/birim")
                        .font(.caption).foregroundStyle(.secondary).frame(width: 32, alignment: .leading)
                }
                .frame(width: 120)
                CommitField("Kullanım başı", value: NumberText.format(res.costPerUse)) { text in
                    if let v = number(text, "Kullanım başı ücret") { vm.updateResource(id: res.id) { $0.costPerUse = v } }
                }
                .frame(width: 84)
                Group {
                    if res.resourceType == .work {
                        let count = vm.leaves(of: res.id).count
                        Button { onLeave = res } label: {
                            Label(count == 0 ? "Ekle" : "\(count)", systemImage: "calendar").font(.caption)
                        }
                        .buttonStyle(.link)
                        .help("İzin günlerini düzenle")
                    } else {
                        Text("–").foregroundStyle(.secondary)
                    }
                }
                .frame(width: 58)
                Text("\(assigned.count)").frame(width: 44, alignment: .trailing)
                Text(res.resourceType == .work ? "\(NumberText.format(Double(assigned.reduce(0) { $0 + $1.workMinutes }) / 60)) sa" : "–")
                    .frame(width: 62, alignment: .trailing)
                Text(money(assigned.reduce(0) { $0 + $1.plannedCost })).frame(width: 84, alignment: .trailing)
                Button(role: .destructive) { vm.deleteResource(id: res.id) } label: { Image(systemName: "trash").font(.caption) }
                    .buttonStyle(.plain)
                    .help("Kaynağı Sil")
                    .frame(width: 20)
            }
            .multilineTextAlignment(.trailing)
            .monospacedDigit()

            ForEach(overloads) { overload in
                HStack(spacing: 6) {
                    Label(vm.describe(overload), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .lineLimit(1)
                    Button("Görevleri Göster") { vm.showTasks(of: overload) }
                        .buttonStyle(.link)
                }
                .font(.caption)
                .padding(.leading, 6)
            }
        }
        .padding(.vertical, 2)
    }
}
