import AppKit
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Menü ve gezinme görünümü", .serialized)
@MainActor
struct NavigationTests {
    private func model() -> ProjectViewModel { ProjectViewModel(document: ProjectDocument()) }

    @Test("Simge renkleri açık ve karanlık modda WCAG AA kontrastını sağlar")
    func roleContrast() {
        for role in NavRole.allCases {
            let pair = NavRole.hex(role)
            for (hex, isDark) in [(pair.light, false), (pair.dark, true)] {
                let surface = NavTheme.surface(isDark: isDark), color = NSColor(hex: hex)
                #expect(color.contrast(to: surface) >= 4.5, "\(role) \(isDark)")
                // Basılıyken de simge en az 3:1
                let pressed = surface.blended(withFraction: NavTheme.pressedOpacity, of: color) ?? surface
                #expect(color.contrast(to: pressed) >= 3, "\(role) \(isDark)")
            }
        }
    }

    @Test("macOS'in her vurgu renginde seçili öğe okunur", arguments: [
        0x007AFF, 0x0A84FF, 0x953D96, 0xF74F9E, 0xE0383E, 0xF7821B, 0xFFC600, 0x62BA46, 0x989898, 0xFFFFFF, 0x000000
    ] as [UInt32])
    func accentContrast(hex: UInt32) {
        let accent = NSColor(hex: hex)
        #expect(NavTheme.selectionFill(accent: accent).contrast(to: .white) >= 4.5)
        for isDark in [false, true] {
            let text = NavTheme.selectionText(accent: accent, isDark: isDark)
            #expect(text.contrast(to: NavTheme.selectedSurface(accent: accent, isDark: isDark)) >= 4.5)
        }
    }

    @Test("Üst sekme her zaman açık ekranı gösterir")
    func ownerTab() {
        let vm = model()
        #expect(vm.screenTab == .view)
        vm.selectedRibbonTab = .resource
        #expect(vm.screenTab == .view)
        vm.activeView = .resourceSheet
        #expect(vm.screenTab == .resource)
        vm.selectedRibbonTab = .view
        #expect(vm.screenTab == .view)
        vm.selectedRibbonTab = .task
        #expect(vm.screenTab == .resource)
        vm.selectedRibbonTab = .dashboard
        #expect(vm.screenTab == .dashboard && vm.screenTitle == RibbonTab.dashboard.title)
    }

    @Test("Seçim proje yeniden açılınca geri gelir ve proje dosyasını değiştirmez")
    func memory() throws {
        let name = "ProjeMAC-Test-Navigation"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = model(), second = model(), other = model()
        second.project.id = first.project.id
        for tab in [RibbonTab.view, .dashboard] {
            first.activeView = .resourceSheet
            first.selectedRibbonTab = tab
            NavigationMemory.save(first, in: defaults)
            NavigationMemory.restore(second, from: defaults)
            #expect(second.selectedRibbonTab == tab && second.activeView == .resourceSheet)
        }
        NavigationMemory.restore(other, from: defaults)
        #expect(other.selectedRibbonTab == .task && other.activeView == .gantt)
        for _ in 0..<60 { other.project.id = UUID().uuidString; NavigationMemory.save(other, in: defaults) }
        #expect(defaults.array(forKey: NavigationMemory.key)?.count == 50)
    }
}
