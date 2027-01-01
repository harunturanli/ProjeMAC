import AppKit
import ProjeMACCore
import SwiftUI

/// Looks for a newer version on GitHub, asks the user, then downloads and installs it.
@MainActor
final class AppUpdater {
    static let shared = AppUpdater()

    static let automaticKey = "updateCheckAutomatically"
    static let lastCheckKey = "updateLastCheck"
    static let skippedKey = "updateSkippedVersion"
    static let installingKey = "updateInstallingVersion"

    static let feed = URL(string: "https://api.github.com/repos/harunturanli/projemac/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/harunturanli/projemac/releases/latest")!
    static let assetName = "ProjeMAC_aarch64.dmg"
    static let bundleIdentifier = "com.projemac.app"

    private let defaults = UserDefaults.standard
    private var isBusy = false
    private var staged: StagedUpdate?
    private var progressPanel: NSPanel?
    private var work: Task<Void, Never>?

    /// Nil when run without an app bundle, for example from `swift run`.
    private var currentVersion: AppVersion? {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init)
    }

    // MARK: Checking

    func checkAtLaunch() {
        guard let currentVersion else { return }
        reportFailedInstall(current: currentVersion)
        guard Self.isAutomaticCheckDue(in: defaults, now: Date()) else { return }
        Task {
            // Let the project window appear first
            try? await Task.sleep(for: .seconds(2))
            await check(userInitiated: false)
        }
    }

    static func isAutomaticCheckDue(in defaults: UserDefaults, now: Date) -> Bool {
        guard defaults.object(forKey: automaticKey) as? Bool ?? true else { return false }
        guard let last = defaults.object(forKey: lastCheckKey) as? Date else { return true }
        return abs(now.timeIntervalSince(last)) >= 86_400
    }

    static func shouldOffer(_ version: AppVersion, current: AppVersion, skipped: String?, userInitiated: Bool) -> Bool {
        version > current && (userInitiated || skipped.flatMap(AppVersion.init) != version)
    }

    func check(userInitiated: Bool) async {
        guard !isBusy else { return }
        if staged != nil { return askToRestart() }
        isBusy = true
        defer { isBusy = false }
        do {
            let release = try await Self.fetchLatest()
            defaults.set(Date(), forKey: Self.lastCheckKey)
            guard let currentVersion,
                  Self.shouldOffer(
                      release.version, current: currentVersion,
                      skipped: defaults.string(forKey: Self.skippedKey), userInitiated: userInitiated
                  )
            else {
                if userInitiated {
                    showMessage(L("ProjeMAC güncel"), L("En yeni sürümü kullanıyorsunuz: \(currentVersion?.description ?? L("bilinmiyor"))."))
                }
                return
            }
            // Never cover an open dialog with an offer nobody asked for
            if !userInitiated && NSApp.modalWindow != nil { return }
            offer(release, current: currentVersion)
        } catch {
            if userInitiated { showMessage(L("Güncelleme denetlenemedi"), error.localizedDescription) }
        }
    }

    static func fetchLatest() async throws -> AppRelease {
        var request = URLRequest(url: feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        try requireSuccess(response)
        return try AppRelease(githubJSON: data, assetName: assetName)
    }

    private static func requireSuccess(_ response: URLResponse) throws {
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw UpdateError.server(code) }
    }

    // MARK: Offer

    static func offerAlert(for release: AppRelease, current: AppVersion) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = L("ProjeMAC \(release.version) hazır")
        alert.informativeText = L("Kullandığınız sürüm: \(current). Güncelleme indirilir, doğrulanır ve ProjeMAC yeniden açılır.")
        alert.addButton(withTitle: L("Güncelle"))
        alert.addButton(withTitle: L("Daha Sonra")).keyEquivalent = "\u{1b}"
        alert.addButton(withTitle: L("Bu Sürümü Atla"))
        if !release.notes.isEmpty {
            let scroll = NSTextView.scrollableTextView()
            scroll.frame = NSRect(x: 0, y: 0, width: 360, height: 150)
            scroll.borderType = .bezelBorder
            if let text = scroll.documentView as? NSTextView {
                text.isEditable = false
                text.string = release.notes
                text.font = .systemFont(ofSize: 12)
                text.textColor = .labelColor
                text.textContainerInset = NSSize(width: 4, height: 6)
            }
            alert.accessoryView = scroll
        }
        return alert
    }

    private func offer(_ release: AppRelease, current: AppVersion) {
        switch Self.offerAlert(for: release, current: current).runModal() {
        case .alertFirstButtonReturn:
            work = Task { await download(release) }
        case .alertThirdButtonReturn:
            defaults.set(release.version.description, forKey: Self.skippedKey)
        default:
            break
        }
    }

    // MARK: Download and install

    func download(_ release: AppRelease) async {
        let target = Bundle.main.bundleURL
        guard UpdateInstaller.canReplace(target) else {
            return showMessage(L("Güncelleme kurulamıyor"), UpdateError.notWritable.localizedDescription, page: release.pageURL)
        }
        isBusy = true
        showProgress(for: release.version)
        defer {
            isBusy = false
            progressPanel?.close()
            progressPanel = nil
        }
        do {
            let (file, response) = try await URLSession.shared.download(from: release.downloadURL)
            defer { try? FileManager.default.removeItem(at: file) }
            try Self.requireSuccess(response)
            let id = Self.bundleIdentifier
            let result = try await Task.detached {
                try UpdateInstaller.verifyChecksum(of: file, sha256: release.sha256)
                return try UpdateInstaller.stage(diskImage: file, version: release.version, bundleIdentifier: id, target: target)
            }.value
            if Task.isCancelled {
                try? FileManager.default.removeItem(at: result.folder)
                return
            }
            staged = result
            defaults.set(release.version.description, forKey: Self.installingKey)
        } catch {
            if Task.isCancelled { return }
            progressPanel?.close()
            return showMessage(L("Güncelleme yapılamadı"), error.localizedDescription, page: release.pageURL)
        }
        // Quitting lets every document save itself or ask; cancelling there leaves the update for the next quit.
        quit()
    }

    /// Quits from the run loop instead of from inside a task, so the progress window is gone and
    /// saving documents (which needs the main actor) is not held up.
    private func quit() {
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }

    private func askToRestart() {
        let alert = NSAlert()
        alert.messageText = L("Güncelleme kurulmaya hazır")
        alert.informativeText = L("ProjeMAC kapandığında yeni sürüm kurulur ve uygulama yeniden açılır.")
        alert.addButton(withTitle: L("Yeniden Başlat"))
        alert.addButton(withTitle: L("Daha Sonra"))
        if alert.runModal() == .alertFirstButtonReturn { quit() }
    }

    /// Called while the app quits, after all documents have been handled.
    func installStagedUpdate() {
        guard let staged else { return }
        _ = try? UpdateInstaller.installAfterExit(of: ProcessInfo.processInfo.processIdentifier, staged)
    }

    private func reportFailedInstall(current: AppVersion) {
        guard let wanted = defaults.string(forKey: Self.installingKey).flatMap(AppVersion.init) else { return }
        defaults.removeObject(forKey: Self.installingKey)
        guard current < wanted else { return }
        showMessage(
            L("Güncelleme tamamlanamadı"),
            L("ProjeMAC \(wanted) kurulamadı, önceki sürüm duruyor. Yeni sürümü indirme sayfasından kurabilirsiniz."),
            page: Self.releasesPage
        )
    }

    // MARK: Windows

    private func showMessage(_ title: String, _ text: String, page: URL? = nil) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: L("Tamam"))
        if page != nil { alert.addButton(withTitle: L("İndirme Sayfasını Aç")) }
        if alert.runModal() == .alertSecondButtonReturn, let page { NSWorkspace.shared.open(page) }
    }

    private func showProgress(for version: AppVersion) {
        let view = HStack(spacing: 12) {
            ProgressView().controlSize(.small)
            Text(L("ProjeMAC \(version.description) indiriliyor…"))
            Spacer()
            Button(L("Vazgeç")) { [weak self] in self?.work?.cancel() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(16)
        .frame(width: 340)
        let panel = NSPanel(contentViewController: NSHostingController(rootView: view))
        panel.styleMask = [.titled]
        panel.title = L("Güncelleme")
        panel.isReleasedWhenClosed = false
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        progressPanel = panel
    }
}

/// ProjeMAC > Güncellemeleri Denetle…
struct UpdateCommands: Commands {
    /// Rebuilds the menus when it changes
    let language: AppLanguage
    @AppStorage(AppUpdater.automaticKey) private var automatic = true

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button(L("Güncellemeleri Denetle…")) { Task { await AppUpdater.shared.check(userInitiated: true) } }
            Toggle(L("Güncellemeleri Otomatik Denetle"), isOn: $automatic)
        }
    }
}
