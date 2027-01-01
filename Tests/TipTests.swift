import AppKit
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Düğme etiketleri", .serialized)
@MainActor
struct TipTests {
    @Test("Kısayol başlıktan ayrılır, öteki parantezler başlıkta kalır")
    func shortcut() {
        #expect(TipText("Kes (⌘X)").title == "Kes")
        #expect(TipText("Kes (⌘X)").keys == "⌘X")
        #expect(TipText("Girintile (Tab)").keys == "Tab")
        #expect(TipText("Çıkıntıla (⇧Tab)").keys == "⇧Tab")
        #expect(TipText("Bolluk (Slack)").title == "Bolluk (Slack)")
        #expect(TipText("Bolluk (Slack)").keys == nil)
        #expect(TipText("Proje Ayarları: Köprü (2. etap)").keys == nil)
        #expect(TipText("()").title == "()")
    }

    @Test("Etiket düğmenin altında, ekranın içinde açılır")
    func position() {
        let screen = NSRect(x: 0, y: 0, width: 1000, height: 800), size = NSSize(width: 200, height: 50)
        let middle = TipController.origin(of: size, at: NSRect(x: 480, y: 700, width: 40, height: 30), on: screen)
        #expect(middle == NSPoint(x: 400, y: 644))
        #expect(TipController.origin(of: size, at: NSRect(x: 0, y: 700, width: 40, height: 30), on: screen).x == 4)
        #expect(TipController.origin(of: size, at: NSRect(x: 970, y: 700, width: 30, height: 30), on: screen).x == 796)
        #expect(TipController.origin(of: size, at: NSRect(x: 480, y: 20, width: 40, height: 30), on: screen).y == 56)
    }

    /// Şeridin her sekmesindeki etiketler, pencerede göründükleri gibi.
    private func ribbonTips(_ language: AppLanguage, showsTips: Bool = true) throws -> [TipText] {
        try AppLanguage.$override.withValue(language) {
            let vm = ProjectViewModel(document: try ProjectDocument())
            var found: [TipText] = []
            for tab in RibbonTab.allCases {
                vm.selectedRibbonTab = tab
                let host = NSHostingView(rootView: RibbonView(vm: vm).environment(\.showsTips, showsTips))
                host.frame = NSRect(x: 0, y: 0, width: 1800, height: 110)
                let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: true)
                window.isReleasedWhenClosed = false
                window.contentView = host
                host.layoutSubtreeIfNeeded()
                func collect(_ view: NSView) {
                    if let text = (view as? TipAnchorView)?.text, !found.contains(text) { found.append(text) }
                    view.subviews.forEach(collect)
                }
                collect(host)
            }
            return found
        }
    }

    @Test("Şeritteki her düğmenin dört dilde başlığı ve açıklaması vardır", arguments: AppLanguage.allCases)
    func everyRibbonButton(language: AppLanguage) throws {
        let tips = try ribbonTips(language)
        // 6 sekme, 7 araç, 24 görev, 3 kaynak, 14 proje, 5 görünüm, 5 biçim ve 1 müşteri özeti
        #expect(tips.count >= 60, "\(tips.count)")
        for tip in tips {
            #expect(tip.detail?.isEmpty == false, "\(tip.title)")
            if language != .turkish {
                // "İ", "ı", "ş" ve "ğ" bu dillerde yoktur
                #expect(!(tip.title + (tip.detail ?? "")).contains { "ğışĞİŞ".contains($0) }, "\(language): \(tip)")
            }
            let size = NSHostingView(rootView: TipView(text: tip)).fittingSize
            #expect(size.width <= 330 && size.height <= 90, "\(language): \(tip) \(size)")
        }
    }

    @Test("Komut paleti açıkken alttaki düğmeler etiket göstermez")
    func silentUnderPalette() throws {
        #expect(try ribbonTips(.turkish, showsTips: false).isEmpty)
    }

    @Test("Yeni düğmeler etiketsiz kalmaz: sistemin gecikmeli ipucu kullanılmaz")
    func noSystemTooltips() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: "Sources")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        for case let url as URL in files where url.pathExtension == "swift" {
            #expect(!(try String(contentsOf: url, encoding: .utf8)).contains(".help("), "\(url.lastPathComponent)")
        }
    }
}
