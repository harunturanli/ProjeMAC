import SwiftUI

struct SplitWBSGanttView: View {
    @ObservedObject var vm: ProjectViewModel

    var body: some View {
        HSplitView {
            WBSTableView(vm: vm)
                .overlay {
                    if vm.tasks.isEmpty {
                        ContentUnavailableView {
                            Label("Henüz görev yok", systemImage: "list.bullet.indent")
                        } description: {
                            Text("İlk görevi ekleyin veya Proje sekmesinden bir dosya içe aktarın.")
                        } actions: {
                            Button("Görev Ekle") { vm.addTask() }
                                .buttonStyle(.borderedProminent)
                            Button("Örnek Projeyi Yükle") { vm.loadSampleProject() }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .padding(.top, GanttTimelineHeader.height)
                    }
                }
                .frame(minWidth: 380, idealWidth: 720, maxWidth: 740)
                .layoutPriority(1)
            GanttCanvasView(vm: vm)
                .frame(minWidth: 380, maxWidth: .infinity)
        }
    }
}
