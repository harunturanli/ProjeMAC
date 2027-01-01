import AppKit
import ProjeMACCore
import SwiftUI

/// ProjeMAC > About: one window that is brought back when it is already open.
@MainActor
enum AboutPanel {
    private static var window: NSWindow?

    static func show() {
        let window = Self.window ?? makeWindow()
        Self.window = window
        window.title = L("ProjeMAC Hakkında")
        if !window.isVisible { window.center() }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private static func makeWindow() -> NSWindow {
        let view = AboutView { Self.window?.title = L("ProjeMAC Hakkında") }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        // Not a place for a project tab
        window.tabbingMode = .disallowed
        return window
    }
}

private struct AboutView: View {
    /// The title belongs to the window and does not follow the language by itself
    let languageChanged: () -> Void
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish
    @State private var legalText: LegalText?

    private static let developer = "Harun Turanlı"
    private static let brand = "TrnL Software"
    private static let projects = URL(string: "https://github.com/harunturanli?tab=repositories&type=source")!

    var body: some View {
        VStack(spacing: 16) {
            header
            Divider()
            developerInfo
            Divider()
            license
            Divider()
            HStack {
                Button(L("Hata Bildir")) { Feedback.bug.compose() }
                Button(L("Öneride Bulun")) { Feedback.suggestion.compose() }
                Button(L("Diğer Projelerim")) { NSWorkspace.shared.open(Self.projects) }
            }
            Text(copyright).font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .id(language)
        .environment(\.locale, language.locale)
        .onChange(of: language) { languageChanged() }
        .sheet(item: $legalText) { LegalTextView(text: $0) }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage).resizable().scaledToFit().frame(width: 96, height: 96).accessibilityHidden(true)
            Text("ProjeMAC").font(.title.weight(.semibold))
            Text(L("Sürüm \(Feedback.appVersion) (derleme \(Feedback.buildNumber))"))
                .font(.callout)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            Text(L("Proje planlarını Mac'inizde hazırlamak ve izlemek için yerel proje yönetimi uygulaması."))
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
    }

    private var developerInfo: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 6) {
            row(L("Geliştirici")) { Text(Self.developer).textSelection(.enabled) }
            row(L("Marka")) { Text(Self.brand).textSelection(.enabled) }
            row(L("İletişim")) {
                Button(Feedback.address) { Feedback.writeToDeveloper() }.buttonStyle(.link)
            }
        }
    }

    private func row(_ title: String, @ViewBuilder _ value: () -> some View) -> some View {
        GridRow {
            Text(title).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
            value()
        }
    }

    private var license: some View {
        VStack(spacing: 6) {
            Text(L("Kaynak kodu erişilebilir yazılım, PolyForm Noncommercial License 1.0.0 ile lisanslanmıştır."))
            Text(L("Ticari kullanım için önceden yazılı izin gerekir: \(Feedback.address)")).foregroundStyle(.secondary)
            // The texts come with the app; they are missing when it is run without a bundle
            HStack(spacing: 16) {
                ForEach(LegalText.allCases.filter { $0.url != nil }) { text in
                    Button(text.title) { legalText = text }.buttonStyle(.link)
                }
            }
        }
        .font(.callout)
        .multilineTextAlignment(.center)
    }

    private var copyright: String {
        Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String ?? "Copyright © 2027 \(Self.developer) / \(Self.brand)"
    }
}

private enum LegalText: String, CaseIterable, Identifiable {
    case license = "LICENSE"
    case thirdParty = "THIRD_PARTY_NOTICES"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .license: L("Lisans")
        case .thirdParty: L("Üçüncü taraf bildirimleri")
        }
    }

    var url: URL? { Bundle.main.url(forResource: rawValue, withExtension: self == .license ? "" : "txt") }

    var content: String {
        guard let url else { return "" }
        do { return try String(contentsOf: url, encoding: .utf8) } catch { return UserMessage.text(for: error) }
    }
}

private struct LegalTextView: View {
    let text: LegalText
    @State private var content = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text(text.title).font(.headline).padding(12)
            Divider()
            ScrollView {
                Text(verbatim: content)
                    .font(.callout)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
            .background(Color(nsColor: .textBackgroundColor))
            Divider()
            HStack {
                Spacer()
                Button(L("Kapat")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .padding(12)
        }
        .frame(width: 560, height: 480)
        .onAppear { content = text.content }
    }
}
