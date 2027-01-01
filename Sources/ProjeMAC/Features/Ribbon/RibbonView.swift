import ProjeMACCore
import SwiftUI

struct RibbonView: View {
    @ObservedObject var vm: ProjectViewModel
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .system

    /// In a narrow window the tools give way to the tabs in the middle.
    @State private var isNarrow = false

    private var logoImage: NSImage? {
        if let url = Bundle.main.url(forResource: "logo", withExtension: "png")
            ?? Bundle.module.url(forResource: "logo", withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top strip: project on the left, tabs centred, tools on the right
            ZStack {
                tabPicker
                HStack(spacing: 4) {
                    Button { vm.projectSettingsOpen = true } label: {
                        HStack(spacing: 8) {
                            if let img = logoImage {
                                Image(nsImage: img)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 30, height: 30)
                            } else {
                                Image(systemName: "calendar.badge.clock")
                                    .foregroundStyle(.tint)
                            }
                            Text(vm.project.name)
                                .font(.system(size: 14, weight: .semibold))
                                .lineLimit(1)
                                .frame(maxWidth: isNarrow ? 185 : 220)
                                .fixedSize()
                        }
                    }
                    .buttonStyle(.plain)
                    .help(L("Proje Ayarları: \(vm.project.name)"))

                    Spacer()

                    // Quick Command Palette button (Cmd+K)
                    Button {
                        vm.commandPaletteOpen = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "magnifyingglass")
                            if !isNarrow {
                                Text(L("Komut Paleti"))
                                Text("⌘K")
                                    .font(.system(size: 10, design: .monospaced))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.secondary.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                            }
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.28)))
                    }
                    .buttonStyle(.plain)
                    .help(L("Komut Paleti") + " (⌘K)")
                    .accessibilityLabel(L("Komut Paleti"))

                    // Light / dark mode
                    Menu {
                        Picker(L("Görünüm Modu"), selection: $appearance) {
                            ForEach(AppAppearance.allCases) { mode in
                                Label(mode.title, systemImage: mode.icon).tag(mode)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        Image(systemName: appearance.icon)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .fixedSize()
                    .help(L("Görünüm Modu: \(appearance.title)"))
                    .accessibilityLabel(L("Görünüm Modu"))
                    .padding(.horizontal, 4)
                    .onChange(of: appearance) { _, mode in mode.apply() }

                    LanguageMenu(vm: vm)

                    // Undo / Redo
                    Button { vm.performUndo() } label: { Image(systemName: "arrow.uturn.backward") }
                        .buttonStyle(.plain)
                        .disabled(!vm.undoManager.canUndo)
                        .help(L("Geri Al (⌘Z)"))
                        .padding(.horizontal, 3)

                    Button { vm.performRedo() } label: { Image(systemName: "arrow.uturn.forward") }
                        .buttonStyle(.plain)
                        .disabled(!vm.undoManager.canRedo)
                        .help(L("Yinele (⌘⇧Z)"))
                        .padding(.horizontal, 3)

                    Button {
                        vm.inspectorOpen.toggle()
                    } label: {
                        Image(systemName: "sidebar.right")
                            .foregroundStyle(vm.inspectorOpen ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.plain)
                    .disabled(vm.showsDashboard)
                    .help(L("Detay Paneli (⌘I)"))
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
                    .help(vm.isRibbonCollapsed ? L("Şeridi Genişlet") : L("Şeridi Daralt"))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .onGeometryChange(for: Bool.self) { $0.size.width < 1250 } action: { isNarrow = $0 }

            if !vm.isRibbonCollapsed {
                Divider()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        switch vm.selectedRibbonTab {
                        case .task: taskRibbonContent
                        case .resource: resourceRibbonContent
                        case .project: projectRibbonContent
                        case .view: viewRibbonContent
                        case .format: formatRibbonContent
                        case .dashboard: dashboardRibbonContent
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxHeight: .infinity)
                }
                .frame(height: 58)
            }
        }
        .background(.ultraThinMaterial)
    }

    private var tabPicker: some View {
        HStack(spacing: 2) {
            ForEach(RibbonTab.allCases) { tab in
                let isActive = vm.selectedRibbonTab == tab && (!vm.isRibbonCollapsed || tab == .dashboard)
                Button {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        vm.selectedRibbonTab = tab
                        vm.isRibbonCollapsed = false
                    }
                } label: {
                    Text(tab.title)
                        .font(.system(size: 12.5, weight: isActive ? .semibold : .regular))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(isActive ? Color.accentColor.opacity(0.2) : Color.clear, in: Capsule())
                        .foregroundStyle(isActive ? Color.accentColor : Color.primary)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.secondary.opacity(0.08), in: Capsule())
        .overlay(Capsule().stroke(Color.secondary.opacity(0.22)))
    }

    // MARK: Ribbon Tab Contents

    @ViewBuilder
    private var taskRibbonContent: some View {
        ribbonGroup(L("Ekle")) {
            iconBtn("plus", L("Görev Ekle")) { vm.addTask(type: .task) }
            iconBtn("diamond", L("Kilometre Taşı Ekle")) { vm.addTask(type: .milestone) }
            iconBtn("folder.badge.plus", L("Özet Görev Ekle")) { vm.addTask(type: .summary) }
            iconBtn("trash", L("Görevi Sil")) { vm.deleteSelectedTask() }
        }
        ribbonGroup(L("Pano")) {
            iconBtn("scissors", L("Kes (⌘X)")) { vm.cutSelectedTasks() }
            iconBtn("doc.on.doc", L("Kopyala (⌘C)")) { vm.copySelectedTasks() }
            iconBtn("doc.on.clipboard", L("Yapıştır (⌘V)")) { vm.pasteTasks() }
        }
        ribbonGroup(L("Düzen")) {
            iconBtn("arrow.up", L("Yukarı Taşı (⌃⌘↑)")) { vm.moveSelectedTask(up: true) }
            iconBtn("arrow.down", L("Aşağı Taşı (⌃⌘↓)")) { vm.moveSelectedTask(up: false) }
            iconBtn("plus.square.on.square", L("Çoğalt (⌘D)")) { vm.duplicateSelectedTask() }
            iconBtn("rectangle.compress.vertical", L("Tümünü Daralt")) { vm.setAllCollapsed(true) }
            iconBtn("rectangle.expand.vertical", L("Tümünü Genişlet")) { vm.setAllCollapsed(false) }
        }
        ribbonGroup(L("Hiyerarşi & Bağ")) {
            iconBtn("increase.indent", L("Girintile (Tab)")) { vm.indentSelectedTask() }
            iconBtn("decrease.indent", L("Çıkıntıla (⇧Tab)")) { vm.outdentSelectedTask() }
            iconBtn("link", L("Üstteki Görevle Bağla (⌘L)")) { vm.linkWithPreviousTask() }
            iconBtn("personalhotspot.slash", L("Bağı Kaldır")) { vm.unlinkSelectedTask() }
        }
        ribbonGroup(L("İlerleme")) {
            ForEach([0, 25, 50, 75, 100], id: \.self) { pct in
                Button("\(pct)%") {
                    vm.setPercentOfSelection(Double(pct))
                }
                .controlSize(.small)
            }
        }
        ribbonGroup(L("Planlama")) {
            iconBtn(
                vm.selectedTask?.schedulingMode == .manual ? "hand.raised" : "bolt.fill",
                vm.selectedTask?.schedulingMode == .manual ? L("Planlama: Manuel") : L("Planlama: Otomatik")
            ) {
                vm.toggleSchedulingModeOfSelection()
            }
            iconBtn("info.circle", L("Görev Bilgisi")) { vm.inspectorOpen = true }
        }
    }

    @ViewBuilder
    private var resourceRibbonContent: some View {
        ribbonGroup(L("Kaynak Yönetimi")) {
            ribbonBtn("person.3", L("Kaynak Sayfası"), active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
            ribbonBtn("person.badge.plus", L("Detaydan Ata")) {
                vm.inspectorOpen = true
            }
            ribbonBtn("chart.bar.doc.horizontal", L("Kaynakları Dengele")) { Task { await vm.levelResources() } }
                .disabled(vm.isLeveling)
                .help(L("Aşırı yüklü görevleri, kaynakları boşalana kadar erteler"))
        }
    }

    @ViewBuilder
    private var projectRibbonContent: some View {
        ribbonGroup(L("Proje")) {
            ribbonBtn("gearshape", L("Proje Ayarları")) { vm.projectSettingsOpen = true }
        }
        ribbonGroup(L("Takvim & Baseline")) {
            ribbonBtn("calendar", L("Çalışma Takvimi")) { vm.calendarSettingsOpen = true }
            ribbonBtn("calendar.badge.plus", L("TR Tatilleri Yükle")) { vm.loadTurkeyHolidays() }
            ribbonBtn("flag.checkered", L("Baseline Kaydet")) { vm.captureBaseline0() }
            ribbonBtn("flag.slash", L("Baseline Temizle")) { vm.clearBaseline0() }
            ribbonBtn("arrow.triangle.2.circlepath", L("Yeniden Hesapla")) {
                Task { await vm.rescheduleAndPersist() }
            }
        }
        ribbonGroup(L("Müşteri")) {
            Menu {
                Section(L("Maliyet, kaynak ve not içermez")) { CustomerExportButtons { vm } }
                Button(L("Firma ve Müşteri Bilgileri…")) { vm.customerInfoOpen = true }
            } label: {
                ribbonLabel("person.crop.rectangle", L("Müşteri Çıktısı ▾"))
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.plain)
            .fixedSize()
            .help(L("Müşteriye verilebilecek, maliyet içermeyen çıktılar"))
            .accessibilityLabel(L("Müşteri Çıktısı"))
        }
        ribbonGroup(L("İçe / Dışa Aktar")) {
            ribbonBtn("square.and.arrow.down", L("XML İçe")) { vm.importMSPDIXMLDialog() }
            ribbonBtn("square.and.arrow.up", L("XML Dışa")) { vm.exportMSPDIXMLDialog() }
            ribbonBtn("doc.badge.gearshape", L(".mpp İçe")) { vm.importMPPDialog() }
            ribbonBtn("tablecells", L("CSV İçe")) { vm.importCSVDialog() }
            ribbonBtn("tablecells.badge.ellipsis", L("CSV Dışa")) { vm.exportCSVDialog() }
            ribbonBtn("doc.richtext", L("PDF Baskı")) { vm.exportPDFDialog() }
            ribbonBtn("photo", L("PNG Çıktı")) { vm.exportPNGDialog() }
        }
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L("CPM Süresi: \(String(format: "%.1f", vm.lastScheduleMs)) ms"))
                    .font(.system(size: 11, design: .monospaced))
                Text(L("Görev: \(vm.tasks.count) • Kritik: \(vm.tasks.filter(\.isCritical).count) • Tatil: \(vm.calendarExceptions.count)"))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var viewRibbonContent: some View {
        ribbonGroup(L("Görünümler")) {
            ribbonBtn("chart.bar.xaxis", L("Gantt"), active: vm.activeView == .gantt) { vm.activeView = .gantt }
            ribbonBtn("chart.bar.doc.horizontal", L("Tracking Gantt"), active: vm.activeView == .trackingGantt) {
                vm.activeView = .trackingGantt
            }
            ribbonBtn("person.2", L("Kaynaklar"), active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
        }
        ribbonGroup(L("Zaman Ölçeği (Zoom)")) {
            Picker("", selection: $vm.zoomLevel) {
                ForEach(GanttZoomLevel.allCases) { z in Text(z.title).tag(z) }
            }
            .pickerStyle(.segmented)
            .frame(width: AppLanguage.current == .french ? 310 : 260)
        }
        ribbonGroup(L("Filtre")) {
            Picker("", selection: $vm.filterMode) {
                ForEach(TaskFilterMode.allCases) { f in Text(f.title).tag(f) }
            }
            .labelsHidden()
            .frame(width: 150)
        }
    }

    @ViewBuilder
    private var formatRibbonContent: some View {
        ribbonGroup(L("Gantt Biçimi")) {
            Toggle(L("Kritik Yol"), isOn: $vm.highlightCriticalPath)
            Toggle(L("Bolluk (Slack)"), isOn: $vm.showSlackBars)
            Toggle(L("Baseline Çubuğu"), isOn: $vm.showBaselineBars)
            Toggle(L("WBS Kodları"), isOn: $vm.showWBSCodes)
            Toggle(L("Bugün Çizgisi"), isOn: $vm.showTodayLine)
        }
        .font(.system(size: 11.5))
    }

    @ViewBuilder
    private var dashboardRibbonContent: some View {
        ribbonGroup(L("Proje")) {
            ribbonBtn("gearshape", L("Proje Ayarları")) { vm.projectSettingsOpen = true }
            ribbonBtn("flag.checkered", L("Baseline Kaydet")) { vm.captureBaseline0() }
            ribbonBtn("chart.bar.doc.horizontal", L("Kaynakları Dengele")) { Task { await vm.levelResources() } }
                .disabled(vm.isLeveling)
        }
        ribbonGroup(L("Müşteri")) {
            Menu {
                Section(L("Maliyet, kaynak ve kritik yol içermez")) { CustomerDashboardButtons { vm } }
                Button(L("Firma ve Müşteri Bilgileri…")) { vm.customerInfoOpen = true }
            } label: {
                ribbonLabel("person.crop.rectangle", L("Müşteri Özeti ▾"))
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.plain)
            .fixedSize()
            .help(L("Bu sayfanın müşteriye verilebilecek, maliyet içermeyen çıktısı"))
            .accessibilityLabel(L("Müşteri Özeti"))
        }
        Text(L("Kartlardaki görevlere tıklayınca Gantt'ta açılır."))
            .font(.system(size: 11)).foregroundStyle(.secondary)
    }

    private func ribbonGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 2) { content() }
            .padding(.horizontal, 5)
            .frame(height: 40)
            .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.secondary.opacity(0.28)))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
    }

    /// Icon without a caption; the name is shown as tooltip.
    private func iconBtn(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .frame(width: 32, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }

    private func ribbonBtn(_ icon: String, _ title: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { ribbonLabel(icon, title, active: active) }
            .buttonStyle(.plain)
    }

    private func ribbonLabel(_ icon: String, _ title: String, active: Bool = false) -> some View {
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
        .contentShape(Rectangle()) // also the gap between icon and text
    }
}

/// One button per format, for the ribbon and the menu bar.
struct CustomerExportButtons: View {
    let viewModel: () -> ProjectViewModel?
    /// Makes a menu build its items again after the language has changed
    var language = AppLanguage.current

    var body: some View {
        ForEach(CustomerExport.Format.allCases) { format in
            Button { viewModel()?.exportForCustomerDialog(format) } label: { Label(L("\(format.title)…"), systemImage: format.icon) }
        }
        Divider()
        CustomerDashboardButtons(viewModel: viewModel)
    }
}

struct CustomerDashboardButtons: View {
    let viewModel: () -> ProjectViewModel?
    /// Makes a menu build its items again after the language has changed
    var language = AppLanguage.current

    var body: some View {
        ForEach(CustomerDashboardPage.formats) { format in
            Button { viewModel()?.exportDashboardForCustomerDialog(format) } label: {
                Label(L("Durum Özeti: \(format.title)…"), systemImage: "chart.pie")
            }
        }
    }
}
