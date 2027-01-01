import ProjeMACCore
import SwiftUI

struct RibbonView: View {
    @ObservedObject var vm: ProjectViewModel
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .system

    /// In a narrow window the tools give way to the tabs in the middle.
    @State private var isNarrow = false
    /// Draws the selection again after the accent color was changed in System Settings
    @State private var accentChanges = 0
    @Namespace private var tabs
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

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
                HStack(spacing: 2) {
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
                        .padding(.horizontal, 5)
                        .frame(height: 34)
                    }
                    .buttonStyle(NavButtonStyle())
                    .padding(.leading, -5)
                    .tip(L("Proje Ayarları: \(vm.project.name)"), L("Proje adı, başlangıç tarihi ve para birimi"))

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
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: NavTheme.radius))
                        .overlay(RoundedRectangle(cornerRadius: NavTheme.radius).strokeBorder(Color.secondary.opacity(0.28)))
                    }
                    .buttonStyle(NavButtonStyle())
                    .tip(L("Komut Paleti") + " (⌘K)", L("Komutları, görünümleri ve görevleri adıyla bulur"))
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
                        toolIcon(appearance.icon)
                    }
                    .menuStyle(.button)
                    .buttonStyle(NavButtonStyle())
                    .fixedSize()
                    .tip(L("Görünüm Modu: \(appearance.title)"), L("Açık, karanlık ya da Mac'in ayarıyla aynı"))
                    .accessibilityLabel(L("Görünüm Modu"))
                    .onChange(of: appearance) { _, mode in mode.apply() }

                    LanguageMenu(vm: vm)

                    // Undo / Redo
                    Button { vm.performUndo() } label: { toolIcon("arrow.uturn.backward") }
                        .buttonStyle(NavButtonStyle())
                        .disabled(!vm.undoManager.canUndo)
                        .accessibilityLabel(L("Geri Al"))
                        .tip(L("Geri Al (⌘Z)"), L("Son değişikliği geri alır"))

                    Button { vm.performRedo() } label: { toolIcon("arrow.uturn.forward") }
                        .buttonStyle(NavButtonStyle())
                        .disabled(!vm.undoManager.canRedo)
                        .accessibilityLabel(L("Yinele"))
                        .tip(L("Yinele (⌘⇧Z)"), L("Geri alınan değişikliği yeniden uygular"))

                    Button {
                        vm.inspectorOpen.toggle()
                    } label: {
                        toolIcon("sidebar.right")
                    }
                    .buttonStyle(NavButtonStyle(isSelected: vm.inspectorOpen && !vm.showsDashboard))
                    .disabled(vm.showsDashboard)
                    .accessibilityLabel(L("Detay Paneli (⌘I)"))
                    .tip(L("Detay Paneli (⌘I)"), L("Seçili görevin ayrıntılarını gösterir ya da gizler"))

                    Button {
                        withAnimation(reducesMotion ? nil : NavTheme.animation) {
                            vm.isRibbonCollapsed.toggle()
                        }
                    } label: {
                        toolIcon(vm.isRibbonCollapsed ? "chevron.down" : "chevron.up", size: 11)
                    }
                    .buttonStyle(NavButtonStyle())
                    .accessibilityLabel(vm.isRibbonCollapsed ? L("Şeridi Genişlet") : L("Şeridi Daralt"))
                    .tip(
                        vm.isRibbonCollapsed ? L("Şeridi Genişlet") : L("Şeridi Daralt"),
                        vm.isRibbonCollapsed ? L("Sekmenin düğmelerini gösterir") : L("Düğmeleri gizleyip tabloya yer açar")
                    )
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
        .onReceive(NotificationCenter.default.publisher(for: NSColor.systemColorsDidChangeNotification)) { _ in accentChanges += 1 }
    }

    /// An icon of the top strip with a full-size click area.
    private func toolIcon(_ name: String, size: CGFloat = 13) -> some View {
        Image(systemName: name).font(.system(size: size)).frame(width: 26, height: 26)
    }

    private var tabPicker: some View {
        HStack(spacing: 2) {
            ForEach(RibbonTab.allCases) { tab in
                // Selected in a collapsed ribbon too: the tab and the open screen always show where the user is
                let isSelected = vm.selectedRibbonTab == tab, isOwner = vm.screenTab == tab
                Button {
                    withAnimation(reducesMotion ? nil : NavTheme.animation) {
                        vm.selectedRibbonTab = tab
                        vm.isRibbonCollapsed = false
                    }
                } label: {
                    Text(tab.title)
                        .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                }
                .buttonStyle(NavTabStyle(isSelected: isSelected, isOwner: isOwner, namespace: tabs))
                .accessibilityValue(isOwner ? L("Açık ekran: \(vm.screenTitle)") : "")
                .tip(tab.title, tipDetail(of: tab))
            }
        }
        .padding(3)
        .background(Color.secondary.opacity(0.08), in: Capsule())
        .overlay(Capsule().stroke(Color.secondary.opacity(0.22)))
        .id(accentChanges)
    }

    private func tipDetail(of tab: RibbonTab) -> String {
        switch tab {
        case .task: L("Görev ekleme, taşıma, bağlama ve ilerleme")
        case .resource: L("Kişiler, malzemeler, maliyetler ve iş yükü")
        case .project: L("Ayarlar, takvim, baseline ve dosya aktarma")
        case .view: L("Gantt görünümleri, zaman ölçeği ve filtre")
        case .format: L("Gantt'ta hangi çizgi ve çubukların görüneceği")
        case .dashboard: L("Projenin durumu tek sayfada")
        }
    }

    // MARK: Ribbon Tab Contents

    @ViewBuilder
    private var taskRibbonContent: some View {
        ribbonGroup(L("Ekle")) {
            iconBtn("plus", .positive, L("Görev Ekle"), L("Seçili görevin altına yeni bir görev ekler")) { vm.addTask(type: .task) }
            iconBtn("diamond", .positive, L("Kilometre Taşı Ekle"), L("Süresi olmayan önemli bir tarihi işaretler")) { vm.addTask(type: .milestone) }
            iconBtn("folder.badge.plus", .positive, L("Özet Görev Ekle"), L("Altındaki görevleri tek başlıkta toplar")) { vm.addTask(type: .summary) }
            iconBtn("trash", .destructive, L("Görevi Sil"), L("Seçili görevleri alt görevleriyle birlikte siler")) { vm.deleteSelectedTask() }
        }
        ribbonGroup(L("Pano")) {
            iconBtn("scissors", .neutral, L("Kes (⌘X)"), L("Seçili görevleri alt görevleriyle birlikte panoya taşır")) { vm.cutSelectedTasks() }
            iconBtn("doc.on.doc", .neutral, L("Kopyala (⌘C)"), L("Seçili görevleri alt görevleriyle birlikte panoya kopyalar")) { vm.copySelectedTasks() }
            iconBtn("doc.on.clipboard", .neutral, L("Yapıştır (⌘V)"), L("Panodaki görevleri seçili görevin altına ekler")) { vm.pasteTasks() }
        }
        ribbonGroup(L("Sıralama")) {
            iconBtn("arrow.up", .neutral, L("Yukarı Taşı (⌃⌘↑)"), L("Seçili görevi aynı düzeydeki öncekinin üstüne alır")) { vm.moveSelectedTask(up: true) }
            iconBtn("arrow.down", .neutral, L("Aşağı Taşı (⌃⌘↓)"), L("Seçili görevi aynı düzeydeki sonrakinin altına alır")) { vm.moveSelectedTask(up: false) }
            iconBtn("plus.square.on.square", .neutral, L("Çoğalt (⌘D)"), L("Seçili görevlerin alt görevleriyle birlikte kopyasını ekler")) { vm.duplicateSelectedTask() }
            iconBtn("rectangle.compress.vertical", .neutral, L("Tümünü Daralt"), L("Bütün özet görevlerin altını gizler")) { vm.setAllCollapsed(true) }
            iconBtn("rectangle.expand.vertical", .neutral, L("Tümünü Genişlet"), L("Bütün alt görevleri gösterir")) { vm.setAllCollapsed(false) }
        }
        ribbonGroup(L("Hiyerarşi & Bağ")) {
            iconBtn("increase.indent", .neutral, L("Girintile (Tab)"), L("Seçili görevi üstündekinin alt görevi yapar")) { vm.indentSelectedTask() }
            iconBtn("decrease.indent", .neutral, L("Çıkıntıla (⇧Tab)"), L("Seçili görevi bir üst düzeye çıkarır")) { vm.outdentSelectedTask() }
            iconBtn("link", .primary, L("Üstteki Görevle Bağla (⌘L)"), L("Üstteki görev bitince başlatır; birden çok seçili görevi sırayla bağlar")) { vm.linkWithPreviousTask() }
            iconBtn("personalhotspot.slash", .warning, L("Bağı Kaldır"), L("Seçili görevlerin öncüllerini kaldırır")) { vm.unlinkSelectedTask() }
        }
        ribbonGroup(L("İlerleme")) {
            ForEach([0, 25, 50, 75, 100], id: \.self) { pct in
                Button("\(pct)%") {
                    vm.setPercentOfSelection(Double(pct))
                }
                .controlSize(.small)
                .tip(L("İlerleme: \(vm.formats.percent(Double(pct)))"), L("Seçili görevlerin tamamlanan kısmını ayarlar"))
            }
        }
        ribbonGroup(L("Planlama")) {
            iconBtn(
                vm.selectedTask?.schedulingMode == .manual ? "hand.raised" : "bolt.fill",
                vm.selectedTask?.schedulingMode == .manual ? .warning : .primary,
                vm.selectedTask?.schedulingMode == .manual ? L("Planlama: Manuel") : L("Planlama: Otomatik"),
                vm.selectedTask?.schedulingMode == .manual
                    ? L("Tarihleri siz belirlersiniz; tıklayınca otomatiğe geçer")
                    : L("Tarihler öncüllere ve takvime göre hesaplanır; tıklayınca manuele geçer")
            ) {
                vm.toggleSchedulingModeOfSelection()
            }
            iconBtn("info.circle", .helper, L("Görev Bilgisi"), L("Seçili görevin ayrıntı panelini açar")) { vm.inspectorOpen = true }
        }
    }

    @ViewBuilder
    private var resourceRibbonContent: some View {
        ribbonGroup(L("Kaynak Yönetimi")) {
            ribbonBtn("person.3", .primary, L("Kaynak Sayfası"), L("Kaynakları, ücretleri, izinleri ve yükleri listeler"), active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
            ribbonBtn("person.badge.plus", .positive, L("Detaydan Ata"), L("Seçili göreve kaynak atamak için ayrıntı panelini açar")) {
                vm.inspectorOpen = true
            }
            ribbonBtn("chart.bar.doc.horizontal", .analysis, L("Kaynakları Dengele"), L("Aşırı yüklü görevleri, kaynakları boşalana kadar erteler")) { Task { await vm.levelResources() } }
                .disabled(vm.isLeveling)
        }
    }

    @ViewBuilder
    private var projectRibbonContent: some View {
        ribbonGroup(L("Proje")) {
            ribbonBtn("gearshape", .neutral, L("Proje Ayarları"), L("Proje adı, başlangıç tarihi ve para birimi")) { vm.projectSettingsOpen = true }
        }
        ribbonGroup(L("Takvim & Baseline")) {
            ribbonBtn("calendar", .primary, L("Çalışma Takvimi"), L("Çalışma saatleri, molalar, tatiller ve özel günler")) { vm.calendarSettingsOpen = true }
            ribbonBtn("calendar.badge.plus", .positive, L("Ülke Tatilleri"), L("Seçtiğiniz ülkenin resmi ve dini tatillerini takvime ekler")) { vm.holidaysOpen = true }
            ribbonBtn("flag.checkered", .positive, L("Baseline Kaydet"), L("Şimdiki planı, sonradan karşılaştırmak için saklar")) { vm.captureBaseline0() }
            ribbonBtn("flag.slash", .destructive, L("Baseline Temizle"), L("Saklanan karşılaştırma planını siler")) { vm.clearBaseline0() }
            ribbonBtn("arrow.triangle.2.circlepath", .primary, L("Yeniden Hesapla"), L("Bütün tarihleri ve kritik yolu yeniden hesaplar")) {
                Task { await vm.rescheduleAndPersist() }
            }
        }
        ribbonGroup(L("Müşteri")) {
            Menu {
                Section(L("Maliyet, kaynak ve not içermez")) { CustomerExportButtons { vm } }
                Button(L("Firma ve Müşteri Bilgileri…")) { vm.customerInfoOpen = true }
            } label: {
                ribbonLabel("person.crop.rectangle", .analysis, L("Müşteri Çıktısı ▾"))
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(NavButtonStyle(role: .analysis))
            .fixedSize()
            .tip(L("Müşteri Çıktısı"), L("Müşteriye verilebilecek, maliyet içermeyen çıktılar"))
            .accessibilityLabel(L("Müşteri Çıktısı"))
        }
        ribbonGroup(L("İçe / Dışa Aktar")) {
            ribbonBtn("square.and.arrow.down", .primary, L("XML İçe"), L("MS Project XML dosyasını açar; projedeki görevlerin yerine geçer")) { vm.importMSPDIXMLDialog() }
            ribbonBtn("square.and.arrow.up", .analysis, L("XML Dışa"), L("Projeyi MS Project'in açabildiği XML olarak kaydeder")) { vm.exportMSPDIXMLDialog() }
            ribbonBtn("doc.badge.gearshape", .primary, L(".mpp İçe"), L("MS Project dosyasını açar; ayrıca kurulan dönüştürücü gerekir")) { vm.importMPPDialog() }
            ribbonBtn("tablecells", .primary, L("CSV İçe"), L("Excel'den kaydedilen CSV'deki görevleri projeye ekler")) { vm.importCSVDialog() }
            ribbonBtn("tablecells.badge.ellipsis", .analysis, L("CSV Dışa"), L("Görevleri Excel'de açılan bir tablo olarak kaydeder")) { vm.exportCSVDialog() }
            ribbonBtn("doc.richtext", .analysis, L("PDF Baskı"), L("Tabloyu ve Gantt'ı baskıya hazır sayfalar olarak kaydeder")) { vm.exportPDFDialog() }
            ribbonBtn("photo", .analysis, L("PNG Çıktı"), L("Tabloyu ve Gantt'ı tek bir görsel olarak kaydeder")) { vm.exportPNGDialog() }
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
            ribbonBtn("chart.bar.xaxis", .primary, L("Gantt"), L("Görev tablosu ve zaman çizelgesi"), active: vm.activeView == .gantt) { vm.activeView = .gantt }
            ribbonBtn("chart.bar.doc.horizontal", .analysis, L("Tracking Gantt"), L("Planı baseline ile karşılaştırır ve gecikmeleri gösterir"), active: vm.activeView == .trackingGantt) {
                vm.activeView = .trackingGantt
            }
            ribbonBtn("person.2", .primary, L("Kaynaklar"), L("Kaynakları, ücretleri, izinleri ve yükleri listeler"), active: vm.activeView == .resourceSheet) {
                vm.activeView = .resourceSheet
            }
        }
        ribbonGroup(L("Zaman Ölçeği (Zoom)")) {
            Picker("", selection: $vm.zoomLevel) {
                ForEach(GanttZoomLevel.allCases) { z in Text(z.title).tag(z) }
            }
            .pickerStyle(.segmented)
            .fixedSize() // as wide as the names in each language need
            .tip(L("Zaman Ölçeği (Zoom)"), L("Gantt'ta bir sütunun ne kadar süreyi gösterdiği"))
        }
        ribbonGroup(L("Filtre")) {
            Picker("", selection: $vm.filterMode) {
                ForEach(TaskFilterMode.allCases) { f in Text(f.title).tag(f) }
            }
            .labelsHidden()
            .frame(width: 150)
            .tip(L("Filtre"), L("Tabloda ve Gantt'ta yalnızca seçilen türdeki görevleri gösterir"))
        }
    }

    @ViewBuilder
    private var formatRibbonContent: some View {
        ribbonGroup(L("Gantt Biçimi")) {
            Toggle(L("Kritik Yol"), isOn: $vm.highlightCriticalPath)
                .tip(L("Kritik Yol"), L("Gecikirse projenin bitişini erteleyen görevleri vurgular"))
            Toggle(L("Bolluk (Slack)"), isOn: $vm.showSlackBars)
                .tip(L("Bolluk (Slack)"), L("Bir görevin bitişi geciktirmeden ne kadar kayabileceğini çizer"))
            Toggle(L("Baseline Çubuğu"), isOn: $vm.showBaselineBars)
                .tip(L("Baseline Çubuğu"), L("Saklanan planı her görevin altında gri çubukla gösterir"))
            Toggle(L("WBS Kodları"), isOn: $vm.showWBSCodes)
                .tip(L("WBS Kodları"), L("Görevlerin sıra düzenini gösteren numaralar (1.2.3)"))
            Toggle(L("Bugün Çizgisi"), isOn: $vm.showTodayLine)
                .tip(L("Bugün Çizgisi"), L("Gantt'ta bugünü dikey çizgiyle işaretler"))
        }
        .font(.system(size: 11.5))
    }

    @ViewBuilder
    private var dashboardRibbonContent: some View {
        ribbonGroup(L("Proje")) {
            ribbonBtn("gearshape", .neutral, L("Proje Ayarları"), L("Proje adı, başlangıç tarihi ve para birimi")) { vm.projectSettingsOpen = true }
            ribbonBtn("flag.checkered", .positive, L("Baseline Kaydet"), L("Şimdiki planı, sonradan karşılaştırmak için saklar")) { vm.captureBaseline0() }
            ribbonBtn("chart.bar.doc.horizontal", .analysis, L("Kaynakları Dengele"), L("Aşırı yüklü görevleri, kaynakları boşalana kadar erteler")) { Task { await vm.levelResources() } }
                .disabled(vm.isLeveling)
        }
        ribbonGroup(L("Müşteri")) {
            Menu {
                Section(L("Maliyet, kaynak ve kritik yol içermez")) { CustomerDashboardButtons { vm } }
                Button(L("Firma ve Müşteri Bilgileri…")) { vm.customerInfoOpen = true }
            } label: {
                ribbonLabel("person.crop.rectangle", .analysis, L("Müşteri Özeti ▾"))
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(NavButtonStyle(role: .analysis))
            .fixedSize()
            .tip(L("Müşteri Özeti"), L("Bu sayfanın müşteriye verilebilecek, maliyet içermeyen çıktısı"))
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

    /// Icon without a caption; the popup shows its name.
    private func iconBtn(_ icon: String, _ role: NavRole, _ title: String, _ detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(role.color)
                .frame(width: 32, height: 30)
        }
        .buttonStyle(NavButtonStyle(role: role))
        .accessibilityLabel(title)
        .tip(title, detail)
    }

    private func ribbonBtn(
        _ icon: String, _ role: NavRole, _ title: String, _ detail: String, active: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) { ribbonLabel(icon, role, title, active: active) }
            .buttonStyle(NavButtonStyle(role: role, isSelected: active))
            .tip(title, detail)
    }

    /// The icon shows the kind of command; a selected one takes the color of the selection.
    private func ribbonLabel(_ icon: String, _ role: NavRole, _ title: String, active: Bool = false) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(active ? NavTheme.selectionText : role.color)
            Text(title)
                .font(.system(size: 10, weight: active ? .semibold : .regular))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.top, 2)
        .padding(.bottom, 6) // room for the mark of a selected button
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
