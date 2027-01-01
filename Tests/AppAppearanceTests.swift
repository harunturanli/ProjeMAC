import AppKit
import Foundation
import Testing
@testable import ProjeMAC

@Suite("Görünüm Modu")
struct AppAppearanceTests {
    @Test("Kayıtlı seçim okunur; kayıt yoksa veya geçersizse sistem ayarı izlenir")
    func savedChoice() throws {
        let name = "ProjeMAC-Test-Appearance" // sabit ad: her çalıştırma yeni bir tercih dosyası bırakmasın
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(AppAppearance.saved(in: defaults) == .system)
        for mode in AppAppearance.allCases {
            defaults.set(mode.rawValue, forKey: AppAppearance.storageKey)
            #expect(AppAppearance.saved(in: defaults) == mode)
        }
        defaults.set("bozuk", forKey: AppAppearance.storageKey)
        #expect(AppAppearance.saved(in: defaults) == .system)
    }

    @Test("Seçimler doğru macOS görünümüne karşılık gelir")
    func mapping() {
        #expect(AppAppearance.system.nsAppearance == nil)
        #expect(AppAppearance.light.nsAppearance?.name == .aqua)
        #expect(AppAppearance.dark.nsAppearance?.name == .darkAqua)
    }
}
