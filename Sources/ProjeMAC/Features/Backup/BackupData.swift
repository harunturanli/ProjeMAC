import AppKit
import ProjeMACCore

/// A project that can go into a backup: a file, an open window or both.
struct BackupProject: Identifiable {
    let id: String
    let name: String
    let url: URL?
    fileprivate(set) weak var window: NSWindow?

    /// The folder as a person would write it, such as "~/Documents".
    var folder: String? { url.map { ($0.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath } }

    init(file url: URL) {
        let url = url.resolvingSymlinksInPath().standardizedFileURL
        self.init(id: url.path, name: url.deletingPathExtension().lastPathComponent, url: url)
    }

    private init(id: String, name: String, url: URL?) {
        self.id = id
        self.name = name
        self.url = url
    }

    @MainActor
    fileprivate static func open(in window: NSWindow, vm: ProjectViewModel) -> BackupProject {
        let file = (window.windowController?.document as? NSDocument)?.fileURL
        var project = file.map { BackupProject(file: $0) }
            ?? BackupProject(id: "window-\(ObjectIdentifier(window).hashValue)", name: vm.project.name, url: nil)
        project.window = window
        return project
    }

    /// Everything on screen counts, saved or not. An unchanged project is taken from its file.
    @MainActor
    fileprivate func source() throws -> BackupSource {
        if let window, let vm = ProjectWindows.all.first(where: { $0.window === window })?.vm {
            vm.pendingText.finish()
            if window.firstResponder is NSTextView { window.makeFirstResponder(nil) }
            vm.saveNow()
            if url == nil || (window.windowController?.document as? NSDocument)?.isDocumentEdited != false {
                do { return .project(name: name, folder: folder, content: .data(try vm.document.snapshot())) } catch {
                    throw BackupError.unreadable(name, reason: UserMessage.text(for: error))
                }
            }
        }
        guard let url else { throw BackupError.unreadable(name, reason: L("Pencere kapatılmış.")) }
        return .project(name: name, folder: folder, content: .file(url))
    }
}

/// Collects what belongs into a backup and puts the preferences of one back.
@MainActor
enum BackupData {
    /// Open projects, recently used ones and every project file that Spotlight knows on this Mac.
    static func findProjects() async -> [BackupProject] {
        var projects = ProjectWindows.all.compactMap { window, vm -> BackupProject? in
            let document = window.windowController?.document as? NSDocument
            // The empty project the app starts with
            if document?.fileURL == nil, vm.tasks.isEmpty, document?.isDocumentEdited != true { return nil }
            return BackupProject.open(in: window, vm: vm)
        }
        let files = NSDocumentController.shared.recentDocumentURLs + (await ProjectFileSearch().run())
        for url in files where url.pathExtension.lowercased() == "mproj" && FileManager.default.fileExists(atPath: url.path) {
            add(url, to: &projects)
        }
        return projects.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func add(_ url: URL, to projects: inout [BackupProject]) {
        let project = BackupProject(file: url)
        if !projects.contains(where: { $0.id == project.id }) { projects.append(project) }
    }

    /// Reads the open projects at once, so that all of them show the same moment.
    static func sources(_ projects: [BackupProject], skipsUnreadable: Bool = false) throws -> [BackupSource] {
        var sources: [BackupSource] = []
        for project in projects {
            do { sources.append(try project.source()) } catch { if !skipsUnreadable { throw error } }
        }
        if let logo = CompanyProfileStore().load().logo { sources.append(.companyLogo(logo)) }
        return sources
    }

    static var settings: BackupSettings {
        let defaults = UserDefaults.standard
        return BackupSettings(
            language: AppLanguage.current.rawValue, appearance: AppAppearance.saved().rawValue,
            checksForUpdates: defaults.object(forKey: AppUpdater.automaticKey) as? Bool ?? true, companyName: CompanyProfileStore().load().name
        )
    }

    /// Takes over what the backup has; everything else stays. Only storing the company can fail, so it comes first.
    static func apply(_ settings: BackupSettings, companyLogo: Data?) throws {
        let store = CompanyProfileStore()
        let old = store.load()
        var company = old
        if let name = settings.companyName, !name.isEmpty { company.name = name }
        if let companyLogo { company.logo = companyLogo }
        if company != old { try store.save(company) }
        if let value = settings.checksForUpdates { UserDefaults.standard.set(value, forKey: AppUpdater.automaticKey) }
        if let appearance = settings.appearance.flatMap(AppAppearance.init) {
            UserDefaults.standard.set(appearance.rawValue, forKey: AppAppearance.storageKey)
            appearance.apply()
        }
        if let language = settings.language.flatMap(AppLanguage.init) { AppLanguage.choose(language) }
    }

    static var appVersion: (version: String, build: String) { (Feedback.appVersion, Feedback.buildNumber) }

    // MARK: Safety copy

    private static var safetyFolder: URL { CompanyProfileStore().folder.appending(path: "Backups") }

    /// A backup of this Mac before something is restored. The last five are kept. Who restores an encrypted backup
    /// knows its password, so the copy gets the same one.
    static func makeSafetyCopy(password: String?, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let projects = await findProjects()
        let sources = try Self.sources(projects, skipsUnreadable: true)
        let (settings, app, folder) = (Self.settings, Self.appVersion, Self.safetyFolder)
        return try await Task.detached {
            let output = try BackupArchive.make(
                sources, settings: settings, appVersion: app.version, appBuild: app.build, password: password,
                skipsUnreadable: true, progress: progress
            )
            let fm = FileManager.default
            try fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let url = folder.appending(path: fileName(prefix: "ProjeMAC-Safety"))
            try output.data.write(to: url, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            let all = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == BackupArchive.fileExtension }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            for old in all.dropLast(5) { try? fm.removeItem(at: old) }
            return url
        }.value
    }

    nonisolated static func fileName(prefix: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "\(prefix)-\(formatter.string(from: Date())).\(BackupArchive.fileExtension)"
    }
}

/// Asks the local Spotlight index for project files; nothing leaves the Mac.
@MainActor
private final class ProjectFileSearch: NSObject {
    private let query = NSMetadataQuery()
    private var continuation: CheckedContinuation<[URL], Never>?

    func run() async -> [URL] {
        query.predicate = NSPredicate(format: "%K LIKE[c] '*.mproj'", NSMetadataItemFSNameKey)
        query.searchScopes = [NSMetadataQueryLocalComputerScope]
        NotificationCenter.default.addObserver(self, selector: #selector(finish), name: .NSMetadataQueryDidFinishGathering, object: query)
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            guard query.start() else { return finish() }
            // Spotlight can be switched off or busy
            Task {
                try? await Task.sleep(for: .seconds(10))
                finish()
            }
        }
    }

    @objc private func finish() {
        guard let continuation else { return }
        self.continuation = nil
        query.stop()
        NotificationCenter.default.removeObserver(self)
        let paths = (0..<query.resultCount).compactMap { (query.result(at: $0) as? NSMetadataItem)?.value(forAttribute: NSMetadataItemPathKey) as? String }
        let ignored = ["/.Trash/", "/.Trashes/", "/Library/Caches/", "/Library/Application Support/"]
        continuation.resume(returning: paths.filter { path in !ignored.contains { path.contains($0) } }.map { URL(fileURLWithPath: $0) })
    }
}
