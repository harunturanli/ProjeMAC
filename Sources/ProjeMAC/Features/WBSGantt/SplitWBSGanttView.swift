import ProjeMACCore
import SwiftUI

struct SplitWBSGanttView: View {
    @ObservedObject var vm: ProjectViewModel

    var body: some View {
        HSplitView {
            WBSTableView(vm: vm)
                .overlay {
                    if vm.tasks.isEmpty {
                        ContentUnavailableView {
                            Label(L("Henüz görev yok"), systemImage: "list.bullet.indent")
                        } description: {
                            Text(L("İlk görevi ekleyin veya Proje sekmesinden bir dosya içe aktarın."))
                        } actions: {
                            Button(L("Görev Ekle")) { vm.addTask() }
                                .buttonStyle(.borderedProminent)
                            Button(L("Örnek Projeyi Yükle")) { vm.loadSampleProject() }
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
