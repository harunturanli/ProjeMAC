import AppKit
import ProjeMACCore
import SwiftUI

/// Looks for a newer version on GitHub. Downloading and installing each wait for the user's yes.
@MainActor
final class AppUpdater {
    static let shared = AppUpdater()

    static let automaticKey = "updateCheckAutomatically"
    static let lastCheckKey = "updateLastCheck"
    static let skippedKey = "updateSkippedVersion"
    static let installingKey = "updateInstallingVersion"

    static let repository = "harunturanli/projemac"
    /// GitHub leaves drafts and prereleases out of this answer
    static let feed = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/\(repository)/releases/latest")!
    static let assetName = "ProjeMAC_aarch64.dmg"
    static let bundleIdentifier = "com.projemac.app"

    private let defaults = UserDefaults.standard
    private var isBusy = false
    /// Somebody is waiting for the answer of the running check
    private var isUserWaiting = false
    private var staged: StagedUpdate?
    private var stagedVersion: AppVersion?
    private var isInstallApproved = false
    private var questionWindow: NSWindow?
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
        Task {
            // Let the project window appear first
            try? await Task.sleep(for: .seconds(2))
            guard Self.isAutomaticCheckEnabled(in: defaults) else { return }
            await check(userInitiated: false)
        }
    }

    static func isAutomaticCheckEnabled(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: automaticKey) as? Bool ?? true
    }

    static func shouldOffer(_ version: AppVersion, current: AppVersion, skipped: String?, userInitiated: Bool) -> Bool {
        version.isStable && version > current && (userInitiated || skipped.flatMap(AppVersion.init) != version)
    }

    func check(userInitiated: Bool) async {
        if let questionWindow { return questionWindow.makeKeyAndOrderFront(nil) }
        guard !isBusy else {
            if userInitiated { isUserWaiting = true }
            return
        }
        isUserWaiting = userInitiated
        if staged != nil { return askToInstall() }
        isBusy = true
        defer { isBusy = false }
        do {
            let release = try await Self.fetchLatest()
            defaults.set(Date(), forKey: Self.lastCheckKey)
            // The offer cannot be used below an open dialog
            while NSApp.modalWindow != nil { try await Task.sleep(for: .seconds(1)) }
            guard let currentVersion, release.isStable,
                  Self.shouldOffer(
                      release.version, current: currentVersion,
                      skipped: defaults.string(forKey: Self.skippedKey), userInitiated: isUserWaiting
                  )
            else {
                if isUserWaiting {
                    showMessage(L("ProjeMAC güncel"), L("En yeni sürümü kullanıyorsunuz: \(currentVersion?.description ?? L("bilinmiyor"))."))
                }
                return
            }
            offer(release, current: currentVersion)
        } catch {
            // No connection, no answer in time: nobody asked, so nobody is told
            if isUserWaiting { showMessage(L("Güncelleme denetlenemedi"), UserMessage.text(for: error)) }
        }
    }

    /// Keeps no cookies or cache and sends nothing about the user.
    static func session(limit: TimeInterval) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = limit
        configuration.httpAdditionalHeaders = ["User-Agent": "ProjeMAC"]
        return URLSession(configuration: configuration)
    }

    static func fetchLatest() async throws -> AppRelease {
        var request = URLRequest(url: feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let session = Self.session(limit: 30)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request, delegate: TrustedRedirects())
        try requireSuccess(response)
        return try AppRelease(githubJSON: data, repository: repository, assetName: assetName)
    }

    static func requireSuccess(_ response: URLResponse) throws {
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw UpdateError.server(code) }
    }

    // MARK: Offer

    private func offer(_ release: AppRelease, current: AppVersion) {
        ask(UpdateQuestion(
            title: L("ProjeMAC \(release.version) hazır"),
            text: L("Kullandığınız sürüm: \(current). Güncelleme indirilip doğrulanır; kurmadan önce yeniden sorulur."),
            notes: release.notes,
            accept: L("Güncellemeyi İndir"), skip: L("Bu Sürümü Atla")
        ) { [weak self] answer in
            guard let self else { return }
            switch answer {
            case .accept: work = Task { await self.download(release) }
            case .skip: defaults.set(release.version.description, forKey: Self.skippedKey)
            case .later: break
            }
        })
    }

    /// A window of its own instead of an alert, so that work in the projects goes on. It only takes the keyboard when
    /// the user has asked for it; a Return meant for a task must not answer it.
    private func ask(_ question: UpdateQuestion) {
        questionWindow?.close()
        var question = question
        let answer = question.answer
        question.answer = { [weak self] value in
            self?.questionWindow?.close()
            self?.questionWindow = nil
            answer(value)
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: question))
        window.styleMask = [.titled]
        window.title = L("Güncelleme")
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.tabbingMode = .disallowed
        window.center()
        if isUserWaiting { window.makeKeyAndOrderFront(nil) } else { window.orderFront(nil) }
        questionWindow = window
    }

    // MARK: Download and install

    func download(_ release: AppRelease) async {
        let target = Bundle.main.bundleURL
        guard UpdateInstaller.canReplace(target) else {
            return showMessage(L("Güncelleme kurulamıyor"), UserMessage.text(for: UpdateError.notWritable), page: release.pageURL)
        }
        isBusy = true
        showProgress(for: release.version)
        defer {
            isBusy = false
            progressPanel?.close()
            progressPanel = nil
        }
        let session = Self.session(limit: 1_800)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (file, response) = try await session.download(from: release.downloadURL, delegate: TrustedRedirects())
            defer { try? FileManager.default.removeItem(at: file) }
            try Self.requireSuccess(response)
            let trust = UpdateTrust.ofThisApp
            var signature: Data?
            if trust.publicKey != nil, let url = release.signatureURL {
                let (data, response) = try await session.data(from: url, delegate: TrustedRedirects())
                try Self.requireSuccess(response)
                signature = data
            }
            let id = Self.bundleIdentifier
            let result = try await Task.detached { [signature] in
                try UpdateInstaller.verifyChecksum(of: file, sha256: release.sha256)
                try trust.verify(sha256: release.sha256, signature: signature)
                return try UpdateInstaller.stage(diskImage: file, version: release.version, bundleIdentifier: id, target: target, trust: trust)
            }.value
            if Task.isCancelled {
                try? FileManager.default.removeItem(at: result.folder)
                return
            }
            staged = result
            stagedVersion = release.version
        } catch {
            if Task.isCancelled { return }
            progressPanel?.close()
            return showMessage(L("Güncelleme yapılamadı"), UserMessage.text(for: error), page: release.pageURL)
        }
        // The user may be typing by now
        isUserWaiting = false
        askToInstall()
    }

    /// Quits from the run loop instead of from inside a task, so the progress window is gone and
    /// saving documents (which needs the main actor) is not held up.
    private func quit() {
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }

    private func askToInstall() {
        ask(UpdateQuestion(
            title: L("Güncelleme kurulmaya hazır"),
            text: L("Onaylarsanız ProjeMAC kapanır, yeni sürüm kurulur ve uygulama yeniden açılır."),
            accept: L("Kur ve Yeniden Başlat")
        ) { [weak self] answer in
            guard let self, answer == .accept else { return }
            isInstallApproved = true
            defaults.set(stagedVersion?.description, forKey: Self.installingKey)
            // Quitting lets every document save itself or ask; cancelling there leaves the update for the next quit.
            quit()
        })
    }

    /// Called while the app quits, after all documents have been handled.
    func installStagedUpdate() {
        guard let staged else { return }
        guard isInstallApproved else {
            try? FileManager.default.removeItem(at: staged.folder)
            return
        }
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

/// Follows GitHub to its download servers and nowhere else.
final class TrustedRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        // Without a request the redirect itself becomes the answer, which is then refused
        request.url.map(AppRelease.isTrustedHost) == true ? request : nil
    }
}

struct UpdateQuestion: View {
    enum Answer { case accept, later, skip }

    let title: String
    let text: String
    var notes = ""
    let accept: String
    var skip: String?
    var answer: (Answer) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !notes.isEmpty {
                ScrollView {
                    Text(notes).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(8)
                }
                .frame(height: 180)
                .background(Color(nsColor: .textBackgroundColor))
                .border(Color(nsColor: .separatorColor))
            }
            HStack {
                if let skip { Button(skip) { answer(.skip) } }
                Spacer()
                Button(L("Daha Sonra")) { answer(.later) }.keyboardShortcut(.cancelAction)
                Button(accept) { answer(.accept) }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 460)
    }
}
