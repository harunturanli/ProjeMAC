import SwiftUI

struct SplitWBSGanttView: View {
    @ObservedObject var vm: ProjectViewModel

    var body: some View {
        HSplitView {
            WBSTableView(vm: vm)
                .frame(minWidth: 380, idealWidth: 720, maxWidth: 740)
                .layoutPriority(1)
            GanttCanvasView(vm: vm)
                .frame(minWidth: 380, maxWidth: .infinity)
        }
    }
}
