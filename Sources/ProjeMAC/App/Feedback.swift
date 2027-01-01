import AppKit
import ProjeMACCore

/// Prepares an e-mail to the developer in the user's own mail app. Nothing is sent from here, and apart from the
/// versions of ProjeMAC and macOS nothing about the user or the project is filled in.
@MainActor
enum Feedback {
    case bug
    case suggestion

    static let address = "hrn@trnl.net"
    private static let appName = "ProjeMAC"

    var subject: String {
        let version = Self.appVersion
        return switch self {
        case .bug: L("[Hata] \(Self.appName) - \(version)")
        case .suggestion: L("[Öneri] \(Self.appName) - \(version)")
        }
    }

    var body: String {
        let template = switch self {
        case .bug: L("Ne oldu?\n\n\nNe olmasını bekliyordunuz?\n\n\nHatayı yeniden oluşturmak için adımlar:\n1. \n2. \n3. \n")
        case .suggestion: L("Öneriniz nedir?\n\n\nHangi işinizi kolaylaştırır?\n\n\nŞu anda bunu nasıl yapıyorsunuz?\n\n")
        }
        return template + "\n---\n" + L("ProjeMAC sürümü: \(Self.appVersion)") + "\n" + L("macOS sürümü: \(Self.systemVersion)") + "\n"
    }

    var url: URL? {
        // Mail programs read "+" and "&" differently, so everything but plain letters and digits is encoded
        let plain = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        func encode(_ text: String) -> String {
            text.replacingOccurrences(of: "\n", with: "\r\n").addingPercentEncoding(withAllowedCharacters: plain) ?? ""
        }
        return URL(string: "mailto:\(Self.address)?subject=\(encode(subject))&body=\(encode(body))")
    }

    func compose() { Self.open(url) }

    /// An empty message, for everything else.
    static func writeToDeveloper() { open(URL(string: "mailto:\(address)")) }

    private static func open(_ url: URL?) {
        guard let url, NSWorkspace.shared.urlForApplication(toOpen: url) != nil, NSWorkspace.shared.open(url) else {
            return offerAddress()
        }
    }

    private static func offerAddress() {
        let alert = NSAlert()
        alert.messageText = L("E-posta uygulaması açılamadı")
        alert.informativeText = L("Bize şu adresten yazabilirsiniz: \(address)")
        alert.addButton(withTitle: L("Adresi Kopyala"))
        alert.addButton(withTitle: L("Vazgeç")).keyEquivalent = "\u{1b}"
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(address, forType: .string)
    }

    static var appVersion: String { info("CFBundleShortVersionString") }
    static var buildNumber: String { info("CFBundleVersion") }

    private static func info(_ key: String) -> String {
        Bundle.main.infoDictionary?[key] as? String ?? L("bilinmiyor")
    }

    private static var systemVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }
}
