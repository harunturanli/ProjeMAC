import ProjeMACCore
import SwiftUI

struct RibbonView: View {
    @ObservedObject var vm: ProjectViewModel

    private var logoImage: NSImage? {
        if let url = Bundle.main.url(forResource: "logo", withExtension: "png")
            ?? Bundle.module.url(forResource: "logo", withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Ribbon Tab Strip
            HStack(spacing: 4) {
                HStack(spacing: 6) {
                    if let img = logoImage {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 22, height: 22)
                    } else {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(.tint)
                    }
                    Button { vm.projectSettingsOpen = true } label: {
                        Text(vm.project.name)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                            .frame(maxWidth: 260)
                            .fixedSize()
                    }
                    .buttonStyle(.plain)
                    .help("Proje Ayarları: \(vm.project.name)")
                }
                .padding(.trailing, 10)

                ForEach(RibbonTab.allCases) { tab in
                    Button {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            if vm.selectedRibbonTab == tab && vm.isRibbonCollapsed {
                                vm.isRibbonCollapsed = false
                            } else {
                                vm.selectedRibbonTab = tab
                                vm.isRibbonCollapsed = false
                            }
                        }
                    } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 12, weight: vm.selectedRibbonTab == tab ? .semibold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                vm.selectedRibbonTab == tab && !vm.isRibbonCollapsed
                                    ? Color.accentColor.opacity(0.16)
                                    : Color.clear
                            )
                            .foregroundStyle(vm.selectedRibbonTab == tab ? Color.accentColor : Color.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                // Quick Command Palette button (Cmd+K)
                Button {
                    vm.commandPaletteOpen = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "magnifyingglass")
                        Text("Komut Paleti")
                        Text("⌘K")
                            .font(.system(size: 10, design: .monospaced))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.secondary.opacity(0.16))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)

                // Undo / Redo
                Button { vm.performUndo() } label: { Image(systemName: "arrow.uturn.backward") }
                    .buttonStyle(.plain)
                    .disabled(!vm.undoManager.canUndo)
                    .help("Geri Al (⌘Z)")
                    .padding(.horizontal, 3)

                Button { vm.performRedo() } label: { Image(systemName: "arrow.uturn.forward") }
                    .buttonStyle(.plain)
                    .disabled(!vm.undoManager.canRedo)
                    .help("Yinele (⌘⇧Z)")
                    .padding(.horizontal, 3)

                Button {
                    vm.inspectorOpen.toggle()
                } label: {
                    Image(systemName: "sidebar.right")
                        .foregroundStyle(vm.inspectorOpen ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .help("Detay Paneli (⌘I)")
                .padding(.horizontal, 4)

                Button {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        vm.isRibbonCollapsed.toggle()
                    }
                } label: {
                    Image(systemName: vm.isRibbonCollapsed ? "chevron.down" : "chevron.up")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(vm.isRibbonCollapsed ? "Şeridi Genişlet" : "Şeridi Daralt")
            }
            .padding(.horizontal, 12)
            .frame(height: 34)

            if !vm.isRibbonCollapsed {
                Divider()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        switch vm.selectedRibbonTab {
                        case .task: taskRibbonContent
                        case .resource: resourceRibbonContent
                        case .project: projectRibbonContent
                        case .view: viewRibbonContent
                        case .format: formatRibbonContent
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                }
                .frame(height: 54)
            }
        }
        .background(.ultraThinMaterial)
    }

    // MARK: Ribbon Tab Contents

    @ViewBuilder
    private var taskRibbonContent: some View {
        ribbonGroup("Ekle") {
            ribbonBtn("plus.rectangle", "Görev") { vm.addTask(type: .task) }
            ribbonBtn("diamond.fill", "Kilometre Taşı") { vm.addTask(type: .milestone) }
            ribbonBtn("folder.badge.plus", "Özet") { vm.addTask(type: .summary) }
            ribbonBtn("trash", "Sil") { vm.deleteSelectedTask() }
        }
        Divider().frame(height: 36)
        ribbonGroup("Hiyerarşi & Bağ") {
            ribbonBtn("increase.indent", "Girintile") { vm.indentSelectedTask() }
            ribbonBtn("decrease.indent", "Çıkıntıla") { vm.outdentSelectedTask() }
            ribbonBtn("link", "Bağla (⌘L)") { vm.linkWithPreviousTask() }
            ribbonBtn("link.badge.plus", "Bağı Kaldır") { vm.unlinkSelectedTask() }
        }
        Divider().frame(height: 36)
        ribbonGroup("İlerleme") {
            ForEach([0, 25, 50, 75, 100], id: \.self) { pct in
                Button("\(pct)%") {
                    if let id = vm.selectedTaskId { vm.setPercentComplete(id: id, percent: Double(pct)) }
                }
                .controlSize(.small)
            }
        }
        Divider().frame(height: 36)
        ribbonGroup("Planlama") {
            ribbonBtn(
                vm.selectedTask?.schedulingMode == .manual ? "hand.raised" : "bolt.fill",
                vm.selectedTask?.schedulingMode == .manual ? "Manuel" : "Otomatik"
            ) {
                if let id = vm.selectedTaskId { vm.toggleSchedulingMode(id: id) }
            }
            ribbonBtn("info.circle", "Görev Bilgisi") { vm.inspectorOpen = true }
        }
    }

    @ViewBuilder
    private var resourceRibbonContent: some View {
        ribbonGroup("Kaynak Yönetimi") {
            ribbonBtn("person.3", "Kaynak Sayfası", active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
            ribbonBtn("person.badge.plus", "Detaydan Ata") {
                vm.inspectorOpen = true
            }
        }
    }

    @ViewBuilder
    private var projectRibbonContent: some View {
        ribbonGroup("Proje") {
            ribbonBtn("gearshape", "Proje Ayarları") { vm.projectSettingsOpen = true }
        }
        Divider().frame(height: 36)
        ribbonGroup("Takvim & Baseline") {
            ribbonBtn("calendar.badge.plus", "TR Tatilleri Yükle") { vm.loadTurkeyHolidays() }
            ribbonBtn("flag.checkered", "Baseline Kaydet") { vm.captureBaseline0() }
            ribbonBtn("flag.slash", "Baseline Temizle") { vm.clearBaseline0() }
            ribbonBtn("arrow.triangle.2.circlepath", "Yeniden Hesapla") {
                Task { await vm.rescheduleAndPersist() }
            }
        }
        Divider().frame(height: 36)
        ribbonGroup("İçe / Dışa Aktar") {
            ribbonBtn("square.and.arrow.down", "XML İçe") { vm.importMSPDIXMLDialog() }
            ribbonBtn("square.and.arrow.up", "XML Dışa") { vm.exportMSPDIXMLDialog() }
            ribbonBtn("doc.badge.gearshape", ".mpp İçe") { vm.importMPPDialog() }
            ribbonBtn("tablecells", "CSV İçe") { vm.importCSVDialog() }
            ribbonBtn("tablecells.badge.ellipsis", "CSV Dışa") { vm.exportCSVDialog() }
            ribbonBtn("doc.richtext", "PDF Baskı") { vm.exportPDFDialog() }
            ribbonBtn("photo", "PNG Çıktı") { vm.exportPNGDialog() }
        }
        Divider().frame(height: 36)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("CPM Süresi: \(String(format: "%.1f", vm.lastScheduleMs)) ms")
                    .font(.system(size: 11, design: .monospaced))
                Text("Görev: \(vm.tasks.count) • Kritik: \(vm.tasks.filter(\.isCritical).count) • Tatil: \(vm.calendarExceptions.count)")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var viewRibbonContent: some View {
        ribbonGroup("Görünümler") {
            ribbonBtn("chart.bar.xaxis", "Gantt", active: vm.activeView == .gantt) { vm.activeView = .gantt }
            ribbonBtn("chart.bar.doc.horizontal", "Tracking Gantt", active: vm.activeView == .trackingGantt) {
                vm.activeView = .trackingGantt
            }
            ribbonBtn("person.2", "Kaynaklar", active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
        }
        Divider().frame(height: 36)
        ribbonGroup("Zaman Ölçeği (Zoom)") {
            Picker("", selection: $vm.zoomLevel) {
                ForEach(GanttZoomLevel.allCases) { z in Text(z.rawValue).tag(z) }
            }
            .pickerStyle(.segmented)
            .frame(width: 260)
        }
        Divider().frame(height: 36)
        ribbonGroup("Filtre") {
            Picker("", selection: $vm.filterMode) {
                ForEach(TaskFilterMode.allCases) { f in Text(f.rawValue).tag(f) }
            }
            .labelsHidden()
            .frame(width: 150)
        }
    }

    @ViewBuilder
    private var formatRibbonContent: some View {
        ribbonGroup("Gantt Biçimi") {
            Toggle("Kritik Yol", isOn: $vm.highlightCriticalPath)
            Toggle("Bolluk (Slack)", isOn: $vm.showSlackBars)
            Toggle("Baseline Çubuğu", isOn: $vm.showBaselineBars)
            Toggle("WBS Kodları", isOn: $vm.showWBSCodes)
            Toggle("Bugün Çizgisi", isOn: $vm.showTodayLine)
        }
        .font(.system(size: 11.5))
    }

    private func ribbonGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                content()
            }
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
    }

    private func ribbonBtn(_ icon: String, _ title: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(title)
                    .font(.system(size: 10))
                    .lineLimit(1)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(active ? Color.accentColor.opacity(0.18) : Color.clear)
            .foregroundStyle(active ? Color.accentColor : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}
