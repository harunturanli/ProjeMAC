import AppKit
import ProjeMACCore

/// ProjeMAC > About: the standard panel with the license in the chosen language. It adds name, icon, version and copyright itself.
@MainActor
enum AboutPanel {
    static func show() {
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        center.paragraphSpacing = 6
        let style: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor, .paragraphStyle: center
        ]
        let credits = NSMutableAttributedString(
            string: L("Kaynak kodu erişilebilir yazılım, PolyForm Noncommercial License 1.0.0 ile lisanslanmıştır.") + "\n"
                + L("Ticari kullanım için önceden yazılı izin gerekir: \(Feedback.address)") + "\n",
            attributes: style
        )
        // The full texts come with the app; they are missing when it is run without a bundle
        let files = [(L("Lisans"), "LICENSE", ""), (L("Üçüncü taraf bildirimleri"), "THIRD_PARTY_NOTICES", "txt")]
        for (title, name, type) in files {
            guard let url = Bundle.main.url(forResource: name, withExtension: type) else { continue }
            var link = style
            link[.link] = url
            credits.append(NSAttributedString(string: title, attributes: link))
            credits.append(NSAttributedString(string: "\n", attributes: style))
        }
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate(ignoringOtherApps: true)
    }
}
