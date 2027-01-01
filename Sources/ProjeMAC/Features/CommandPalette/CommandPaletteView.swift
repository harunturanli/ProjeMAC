import ProjeMACCore
import SwiftUI

private struct PaletteEntry: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    var role = NavRole.primary
    let action: () -> Void
}

struct CommandPaletteView: View {
    @ObservedObject var vm: ProjectViewModel
    @State private var query: String = ""
    @FocusState private var isFocused: Bool

    private var entries: [PaletteEntry] {
        var list: [PaletteEntry] = [
            PaletteEntry(id: "cmd-new", title: L("Yeni Görev Ekle"), subtitle: L("Komut • Görev"), icon: "plus.rectangle", role: .positive) {
                vm.addTask(type: .task)
            },
            PaletteEntry(id: "cmd-ms", title: L("Kilometre Taşı Ekle"), subtitle: L("Komut • Görev"), icon: "diamond.fill", role: .positive) {
                vm.addTask(type: .milestone)
            },
            PaletteEntry(id: "cmd-settings", title: L("Proje Ayarları (Ad, Başlangıç, Para Birimi)"), subtitle: L("Komut • Proje"), icon: "gearshape", role: .neutral) {
                vm.projectSettingsOpen = true
            },
            PaletteEntry(id: "cmd-calendar", title: L("Çalışma Takvimi (Çalışma Saatleri, Tatiller)"), subtitle: L("Komut • Takvim"), icon: "calendar") {
                vm.calendarSettingsOpen = true
            },
            PaletteEntry(id: "cmd-level", title: L("Kaynakları Dengele (Aşırı Yükü Gider)"), subtitle: L("Komut • Kaynak"), icon: "chart.bar.doc.horizontal", role: .analysis) {
                Task { await vm.levelResources() }
            },
            PaletteEntry(id: "cmd-b0", title: L("Baseline Kaydet (Slot 0)"), subtitle: L("Komut • Proje"), icon: "flag.checkered", role: .positive) {
                vm.captureBaseline0()
            },
            PaletteEntry(id: "cmd-tr", title: L("Ülke Tatillerini Ekle"), subtitle: L("Komut • Takvim"), icon: "calendar.badge.plus", role: .positive) {
                vm.holidaysOpen = true
            },
            PaletteEntry(id: "cmd-crit", title: L("Kritik Yolu Göster / Gizle"), subtitle: L("Biçim"), icon: "flame", role: .warning) {
                vm.highlightCriticalPath.toggle()
            },
            PaletteEntry(id: "cmd-pdf", title: L("PDF Dışa Aktar (Çok Sayfalı Vektör)"), subtitle: L("Baskı • PDF"), icon: "doc.richtext", role: .analysis) {
                vm.exportPDFDialog()
            },
            PaletteEntry(id: "cmd-png", title: L("PNG Dışa Aktar (Retina)"), subtitle: L("Baskı • PNG"), icon: "photo", role: .analysis) {
                vm.exportPNGDialog()
            },
            PaletteEntry(id: "view-dashboard", title: L("Görünüm: Dashboard"), subtitle: L("Görünüm"), icon: "chart.pie", role: .analysis) {
                vm.selectedRibbonTab = .dashboard
            },
            PaletteEntry(id: "view-gantt", title: L("Görünüm: Gantt Şeması"), subtitle: L("Görünüm"), icon: "chart.bar.xaxis") {
                vm.activeView = .gantt
            },
            PaletteEntry(id: "view-track", title: L("Görünüm: Tracking Gantt"), subtitle: L("Görünüm"), icon: "chart.bar.doc.horizontal", role: .analysis) {
                vm.activeView = .trackingGantt
            },
            PaletteEntry(id: "view-res", title: L("Görünüm: Kaynak Sayfası"), subtitle: L("Görünüm"), icon: "person.3") {
                vm.activeView = .resourceSheet
            }
        ]
        list.append(PaletteEntry(id: "cmd-customer-info", title: L("Firma ve Müşteri Bilgileri (Logo)"), subtitle: L("Müşteri Çıktısı"), icon: "building.2", role: .neutral) {
            vm.customerInfoOpen = true
        })
        list += CustomerExport.Format.allCases.map { format in
            PaletteEntry(id: "cmd-customer-\(format.rawValue)", title: L("Müşteri Çıktısı: \(format.title)"), subtitle: L("Maliyetsiz • Müşteri"), icon: format.icon, role: .analysis) {
                vm.exportForCustomerDialog(format)
            }
        }
        list += CustomerDashboardPage.formats.map { format in
            PaletteEntry(id: "cmd-customer-dashboard-\(format.rawValue)", title: L("Müşteri Durum Özeti: \(format.title)"), subtitle: L("Maliyetsiz • Müşteri"), icon: "chart.pie", role: .analysis) {
                vm.exportDashboardForCustomerDialog(format)
            }
        }

        // Include searchable project tasks
        for task in vm.tasks {
            list.append(
                PaletteEntry(
                    id: "task-\(task.id)",
                    title: "\(task.wbsCode) \(task.name)",
                    subtitle: L("Görev • \(DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: vm.project.hoursPerDay)) • \(NumberText.percent(task.percentComplete))"),
                    icon: task.taskType == .milestone ? "diamond" : (task.taskType == .summary ? "folder" : "checklist"),
                    role: .neutral
                ) {
                    vm.showTask(task.id)
                }
            )
        }

        let trimmed = SearchText.normalize(query)
        guard !trimmed.isEmpty else { return Array(list.prefix(12)) }
        return list.filter {
            SearchText.normalize($0.title).contains(trimmed) || SearchText.normalize($0.subtitle).contains(trimmed)
        }.prefix(14).map { $0 }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture { vm.commandPaletteOpen = false }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(L("Komut, görünüm veya görev ara..."), text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .focused($isFocused)
                        .onSubmit {
                            if let first = entries.first {
                                first.action()
                                vm.commandPaletteOpen = false
                            }
                        }
                    Button { vm.commandPaletteOpen = false } label: {
                        Text("ESC")
                            .font(.system(size: 10, design: .monospaced))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.16))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .buttonStyle(NavButtonStyle())
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel(L("Komut Paletini Kapat"))
                    .tip(L("Komut Paletini Kapat"))
                }
                .padding(14)

                Divider()

                ScrollView {
                    let entries = entries
                    LazyVStack(spacing: 2) {
                        ForEach(entries) { entry in
                            // What the return key runs
                            let isFirst = entry.id == entries.first?.id
                            Button {
                                entry.action()
                                vm.commandPaletteOpen = false
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: entry.icon)
                                        .frame(width: 18)
                                        .foregroundStyle(isFirst ? NavTheme.selectionText : entry.role.color)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(entry.title)
                                            .font(.system(size: 12.5, weight: isFirst ? .semibold : .medium))
                                            .foregroundStyle(.primary)
                                        Text(entry.subtitle)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(isFirst ? AnyShapeStyle(NavTheme.selectionText) : AnyShapeStyle(.secondary))
                                    }
                                    Spacer()
                                    if isFirst { Image(systemName: "return").font(.system(size: 10)).accessibilityHidden(true) }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                            }
                            .buttonStyle(NavButtonStyle(role: entry.role, isSelected: isFirst, mark: .leading))
                        }
                    }
                    .padding(6)
                }
                .frame(maxHeight: 340)
            }
            .frame(width: 520)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.32), radius: 24, y: 10)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.12), lineWidth: 1))
            .padding(.top, 70)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .onAppear { isFocused = true }
    }
}
