import ProjeMACCore
import SwiftUI

struct ResourceSheetView: View {
    @ObservedObject var vm: ProjectViewModel
    @State private var newName = ""
    @State private var newType: ResourceType = .work
    @State private var newRate = ""
    @State private var newCostPerUse = "0"
    @State private var newMaxUnits = "100"

    private var totalProjectCost: Double {
        vm.tasks.filter { $0.outlineLevel == 0 }.reduce(0.0) { $0 + $1.fixedCost + $1.calculatedCost }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Add Resource Bar
            HStack(spacing: 8) {
                TextField("Kaynak Adı (ör. Kıdemli Mühendis)", text: $newName)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 180)
                Picker("Tür", selection: $newType) {
                    Text("İşgücü").tag(ResourceType.work)
                    Text("Malzeme").tag(ResourceType.material)
                    Text("Maliyet").tag(ResourceType.cost)
                }
                .labelsHidden()
                .frame(width: 96)
                TextField("Ücret", text: $newRate)
                    .textFieldStyle(.roundedBorder)
                    .help("Saat veya birim başına ücret")
                    .frame(width: 96)
                TextField("Kullanım Başına", text: $newCostPerUse)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 96)
                TextField("Maks %", text: $newMaxUnits)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 64)
                Button("Kaynak Ekle") {
                    let trimmed = newName.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    let rate = Double(newRate.replacingOccurrences(of: ",", with: ".")) ?? 0
                    let cpu = Double(newCostPerUse.replacingOccurrences(of: ",", with: ".")) ?? 0
                    let maxU = (Double(newMaxUnits.replacingOccurrences(of: ",", with: ".")) ?? 100) / 100.0
                    vm.addResource(name: trimmed, type: newType, standardRate: rate, costPerUse: cpu, maxUnits: max(0.1, maxU))
                    newName = ""
                }
                .buttonStyle(.borderedProminent)

                Spacer()

                Text("Toplam Proje Maliyeti: \(CurrencyText.format(totalProjectCost, currencyCode: vm.project.currencyCode))")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.tint)
            }
            .padding(10)
            .background(.ultraThinMaterial)

            Divider()

            // Resource Table
            List {
                HStack {
                    Text("Kaynak Adı").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Tür").frame(width: 80, alignment: .leading)
                    Text("Kapasite").frame(width: 75, alignment: .trailing)
                    Text("Ücret (\(vm.project.currencyCode)/s)").frame(width: 110, alignment: .trailing)
                    Text("Kullanım Başı").frame(width: 100, alignment: .trailing)
                    Text("Atama").frame(width: 60, alignment: .trailing)
                    Text("").frame(width: 30)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

                ForEach(vm.resources) { res in
                    let asgCount = vm.assignments.filter { $0.resourceId == res.id }.count
                    HStack {
                        Text(res.name).fontWeight(.medium).frame(maxWidth: .infinity, alignment: .leading)
                        Text(res.resourceType == .work ? "İşgücü" : (res.resourceType == .material ? "Malzeme" : "Maliyet"))
                            .font(.caption)
                            .frame(width: 80, alignment: .leading)
                        Text("\(Int((res.maxUnits * 100).rounded()))%")
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 75, alignment: .trailing)
                        Text(String(format: "%.2f", res.standardRate))
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 110, alignment: .trailing)
                        Text(String(format: "%.2f", res.costPerUse))
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 100, alignment: .trailing)
                        Text("\(asgCount)")
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 60, alignment: .trailing)
                        Button(role: .destructive) {
                            vm.deleteResource(id: res.id)
                        } label: {
                            Image(systemName: "trash").font(.caption)
                        }
                        .buttonStyle(.plain)
                        .frame(width: 30)
                    }
                }
            }
        }
    }
}
