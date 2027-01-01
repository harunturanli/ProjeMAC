import AppKit
import ProjeMACCore
import SwiftUI
import UniformTypeIdentifiers

/// File > Full Backup and Restore from Backup. Only one of the two is open at a time.
@MainActor
enum BackupWindow {
    private static var window: NSWindow?
    static let type = UTType(filenameExtension: BackupArchive.fileExtension) ?? .data

    static func showBackup() {
        show(title: L("Tam Yedek Al")) { BackupView(close: close) }
    }

    static func showRestore() {
        if let window { return window.makeKeyAndOrderFront(nil) }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [type]
        panel.message = L("Geri yüklenecek yedek dosyasını seçin.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        show(title: L("Yedekten Geri Yükle")) { RestoreView(file: url, close: close) }
    }

    /// Without a close button: every step has its own button, and work in progress is not hidden.
    private static func show(title: String, _ content: () -> some View) {
        if let window { return window.makeKeyAndOrderFront(nil) }
        let new = NSWindow(contentViewController: NSHostingController(rootView: content()))
        new.styleMask = [.titled]
        new.title = title
        new.isReleasedWhenClosed = false
        new.isRestorable = false
        new.tabbingMode = .disallowed
        new.center()
        new.makeKeyAndOrderFront(nil)
        window = new
    }

    private static func close() {
        window?.close()
        window = nil
    }
}

/// What is being done, and how far it is.
@MainActor
final class BackupWork: ObservableObject {
    @Published private(set) var title: String?
    @Published private(set) var fraction = 0.0
    @Published var problem: String?
    private var task: Task<Void, Never>?

    var isBusy: Bool { title != nil }

    func step(_ title: String) {
        self.title = title
        fraction = 0
    }

    /// Can be called from any thread.
    nonisolated func report(_ value: Double) {
        Task { @MainActor in if isBusy { fraction = value } }
    }

    func start(_ work: @escaping @MainActor () async throws -> Void) {
        guard !isBusy else { return }
        problem = nil
        step("")
        task = Task {
            do { try await work() } catch is CancellationError {} catch { problem = UserMessage.text(for: error) }
            title = nil
        }
    }

    func cancel() { task?.cancel() }

    /// Runs away from the main thread and passes a cancellation on.
    func inBackground<T: Sendable>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
        let task = Task.detached(operation: work)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}

private struct WorkStatus: View {
    @ObservedObject var work: BackupWork

    var body: some View {
        if let title = work.title {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.caption)
                ProgressView(value: work.fraction)
            }
        } else if let problem = work.problem {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
                .font(.callout)
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// What stays behind, in plain words.
private struct DeviceNote: View {
    var body: some View {
        Text(L("ProjeMAC parola, erişim anahtarı ya da Keychain kaydı saklamaz; yeni Mac'te yeniden giriş gerektiren bir alan yoktur. Pencere konumları, son kullanılanlar listesi ve güncelleme geçmişi bu Mac'e özeldir ve aktarılmaz."))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: Backup

private struct BackupView: View {
    let close: () -> Void
    @StateObject private var work = BackupWork()
    @State private var projects: [BackupProject] = []
    @State private var excluded = Set<String>()
    @State private var isSearching = true
    @State private var isEncrypted = true
    @State private var password = ""
    @State private var repeated = ""
    @State private var saved: (url: URL, count: Int)?

    private static let minPassword = 8
    private var chosen: [BackupProject] { projects.filter { !excluded.contains($0.id) } }
    private var isPasswordReady: Bool { !isEncrypted || (password.count >= Self.minPassword && password == repeated) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let saved {
                Label(L("Yedek hazır ve denetlendi: \(saved.count) proje."), systemImage: "checkmark.circle.fill").font(.headline)
                Text(saved.url.lastPathComponent).textSelection(.enabled)
                Text(L("Bu dosyayı yeni Mac'e kopyalayın ve orada Dosya > Yedekten Geri Yükle'yi seçin."))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button(L("Finder'da Göster")) { NSWorkspace.shared.activateFileViewerSelecting([saved.url]) }
                    Button(L("Kapat"), action: close).keyboardShortcut(.defaultAction)
                }
            } else {
                form.disabled(work.isBusy)
                WorkStatus(work: work)
                HStack {
                    Spacer()
                    Button(L("Vazgeç")) { if work.isBusy { work.cancel() } else { close() } }.keyboardShortcut(.cancelAction)
                    Button(L("Yedekle…"), action: start)
                        .keyboardShortcut(.defaultAction)
                        .disabled(isSearching || work.isBusy || !isPasswordReady)
                }
            }
        }
        .padding(20)
        .frame(width: 520)
        .task {
            let found = await BackupData.findProjects()
            // Some may have been added by hand meanwhile
            projects = found + projects.filter { added in !found.contains { $0.id == added.id } }
            isSearching = false
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L("Projeler")).font(.headline)
                if isSearching {
                    ProgressView().controlSize(.small)
                    Text(L("Bu Mac'teki projeler aranıyor…")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Proje Ekle…"), action: addFiles)
            }
            List(projects) { project in
                Toggle(isOn: Binding(
                    get: { !excluded.contains(project.id) },
                    set: { if $0 { excluded.remove(project.id) } else { excluded.insert(project.id) } }
                )) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(project.name)
                        Text(project.folder ?? L("Henüz dosyaya kaydedilmedi")).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                    }
                }
            }
            .frame(height: 190)
            .overlay { if projects.isEmpty && !isSearching { Text(L("Proje bulunamadı.")).foregroundStyle(.secondary) } }
            Text(L("Listede olmayan projeleri, örneğin harici bir diskteyse, “Proje Ekle…” ile ekleyin. Her proje görevleri, kaynakları, takvimi, baseline'ı, ekleri ve logolarıyla birlikte alınır. Firma adı ve logosu, dil ve biçimler, görünüm ve güncelleme tercihi de yedeğe girer."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DeviceNote()
            Toggle(L("Yedeği parola ile şifrele"), isOn: $isEncrypted)
            if isEncrypted {
                SecureField(L("Parola (en az \(Self.minPassword) karakter)"), text: $password)
                SecureField(L("Parolayı yineleyin"), text: $repeated)
                Text(!repeated.isEmpty && password != repeated ? L("Parolalar aynı değil.") : L("Parola hiçbir yerde saklanmaz. Unutursanız yedek açılamaz."))
                    .font(.caption)
                    .foregroundStyle(!repeated.isEmpty && password != repeated ? Color.red : Color.secondary)
            } else {
                Label(L("Şifrelenmemiş yedeği eline geçiren herkes bütün projelerinizi okuyabilir."), systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .textFieldStyle(.roundedBorder)
    }

    private func addFiles() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mproj]
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls { BackupData.add(url, to: &projects) }
    }

    private func start() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [BackupWindow.type]
        panel.nameFieldStringValue = BackupData.fileName(prefix: "ProjeMAC")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let projects = chosen, secret = isEncrypted ? password : nil
        work.start {
            work.step(L("Projeler hazırlanıyor…"))
            let sources = try BackupData.sources(projects)
            let (settings, app) = (BackupData.settings, BackupData.appVersion)
            let output = try await work.inBackground { [work] in
                try BackupArchive.make(
                    sources, settings: settings, appVersion: app.version, appBuild: app.build, password: secret, progress: work.report
                )
            }
            work.step(L("Yedek yazılıyor ve denetleniyor…"))
            try await work.inBackground { [work] in
                // Checked under another name first, so that an older backup is only replaced by a good one
                let fm = FileManager.default
                let folder = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true)
                defer { try? fm.removeItem(at: folder) }
                let draft = folder.appendingPathComponent(url.lastPathComponent)
                try output.data.write(to: draft)
                let check = try BackupArchive.read(try Data(contentsOf: draft), password: secret, progress: work.report)
                guard check.manifest == output.manifest else { throw BackupError.damaged }
                try Task.checkCancellation()
                if fm.fileExists(atPath: url.path) {
                    _ = try fm.replaceItemAt(url, withItemAt: draft)
                } else {
                    try fm.moveItem(at: draft, to: url)
                }
            }
            password = ""
            repeated = ""
            saved = (url, projects.count)
        }
    }
}

// MARK: Restore

private struct RestoreView: View {
    let file: URL
    let close: () -> Void
    @StateObject private var work = BackupWork()
    @State private var needsPassword = false
    @State private var password = ""
    /// Of the opened backup, for the safety copy; forgotten after that
    @State private var backupPassword: String?
    @State private var contents: BackupArchive.Contents?
    @State private var folder = URL.documentsDirectory.appending(path: "ProjeMAC")
    @State private var includesSettings = true
    @State private var done: (result: BackupRestore.Result, safetyCopy: URL)?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let done {
                summary(done.result, safetyCopy: done.safetyCopy)
            } else {
                Group {
                    if let contents { overview(contents) } else { opening }
                }
                .disabled(work.isBusy)
                WorkStatus(work: work)
                HStack {
                    Spacer()
                    Button(L("Vazgeç")) { if work.isBusy { work.cancel() } else { close() } }.keyboardShortcut(.cancelAction)
                    if let contents {
                        Button(L("Geri Yükle")) { restore(contents) }.keyboardShortcut(.defaultAction).disabled(work.isBusy)
                    } else if needsPassword {
                        Button(L("Devam"), action: read).keyboardShortcut(.defaultAction).disabled(work.isBusy || password.isEmpty)
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 520)
        .onAppear(perform: read)
    }

    private var opening: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(file.lastPathComponent).font(.headline)
            if needsPassword {
                Text(L("Bu yedek parola ile korunuyor."))
                SecureField(L("Parola"), text: $password).textFieldStyle(.roundedBorder)
            }
        }
    }

    private func overview(_ contents: BackupArchive.Contents) -> some View {
        let manifest = contents.manifest
        let date = manifest.createdAt.formatted(Date.FormatStyle(date: .long, time: .shortened, locale: AppLanguage.current.locale))
        return VStack(alignment: .leading, spacing: 12) {
            Text(L("Yedeğin İçeriği")).font(.headline)
            Text(L("\(date) tarihinde ProjeMAC \(manifest.appVersion) (derleme \(manifest.appBuild)) ile alındı. Dosya sağlam.")).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            List(Array(contents.projects.enumerated()), id: \.offset) { _, project in
                VStack(alignment: .leading, spacing: 1) {
                    Text(project.entry.name)
                    Text(L("\(project.entry.taskCount ?? 0) görev") + (project.entry.folder.map { " · \($0)" } ?? ""))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                }
            }
            .frame(height: 170)
            .overlay { if contents.projects.isEmpty { Text(L("Yedekte proje yok.")).foregroundStyle(.secondary) } }
            LabeledContent(L("Projelerin Klasörü")) {
                HStack {
                    Text((folder.path as NSString).abbreviatingWithTildeInPath).lineLimit(1).truncationMode(.middle)
                    Button(L("Değiştir…"), action: chooseFolder)
                }
            }
            Toggle(L("Ayarları da geri yükle: firma adı ve logosu, dil ve biçimler, görünüm, güncelleme tercihi"), isOn: $includesSettings)
            if includesSettings && contents.manifest.settings.checksForUpdates == false && BackupData.settings.checksForUpdates == true {
                Label(L("Bu yedekte otomatik güncelleme denetimi kapalı; ayarlar geri yüklenince bu Mac'te de kapanır."), systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(backupPassword == nil ? L("Güvenlik yedeği şifrelenmez; yalnızca bu Mac'teki hesabınız okuyabilir.") : L("Güvenlik yedeği, bu yedeğin parolasıyla şifrelenir."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(L("Önce bu Mac'teki verilerin güvenlik yedeği alınır. Var olan hiçbir proje dosyası değiştirilmez; aynı adlı farklı bir dosya varsa yeni dosyanın adına numara eklenir. Bir sorun çıkarsa yapılanlar geri alınır."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DeviceNote()
        }
    }

    private func summary(_ result: BackupRestore.Result, safetyCopy: URL) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L("Geri yükleme tamamlandı."), systemImage: "checkmark.circle.fill").font(.headline)
            Text(L("\(result.written.count) proje geri yüklendi."))
            if result.renamed > 0 { Text(L("\(result.renamed) projenin adına numara eklendi, çünkü aynı adlı farklı bir dosya vardı.")) }
            if result.unchanged > 0 { Text(L("\(result.unchanged) proje klasörde zaten aynı içerikle vardı.")) }
            HStack {
                Text(L("Önceki verilerin güvenlik yedeği:")).foregroundStyle(.secondary)
                Button(safetyCopy.lastPathComponent) { NSWorkspace.shared.activateFileViewerSelecting([safetyCopy]) }.buttonStyle(.link)
            }
            .font(.callout)
            HStack {
                Spacer()
                if !result.written.isEmpty {
                    Button(L("Finder'da Göster")) { NSWorkspace.shared.activateFileViewerSelecting(result.written) }
                }
                Button(L("Kapat"), action: close).keyboardShortcut(.defaultAction)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url { folder = url }
    }

    private func read() {
        guard contents == nil else { return }
        let file = self.file, secret = password.isEmpty ? nil : password
        work.start {
            work.step(L("Yedek denetleniyor…"))
            do {
                contents = try await work.inBackground { [work] in
                    try BackupArchive.read(try ImportFile.read(file, limit: ImportLimits.maxBackupFile, options: .mappedIfSafe), password: secret, progress: work.report)
                }
                backupPassword = secret
                password = ""
            } catch BackupError.needsPassword {
                needsPassword = true
            }
        }
    }

    private func restore(_ contents: BackupArchive.Contents) {
        let folder = self.folder, includesSettings = self.includesSettings, secret = backupPassword
        work.start {
            work.step(L("Mevcut veriler yedekleniyor…"))
            let safetyCopy = try await BackupData.makeSafetyCopy(password: secret, progress: work.report)
            try Task.checkCancellation()
            work.step(L("Projeler geri yükleniyor…"))
            let result = try await BackupRestore.restore(contents, to: folder, progress: work.report) {
                if includesSettings { try BackupData.apply(contents.manifest.settings, companyLogo: contents.companyLogo) }
            }
            done = (result, safetyCopy)
            backupPassword = nil
        }
    }
}
