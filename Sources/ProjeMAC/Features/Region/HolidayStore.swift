import Foundation
import ProjeMACCore

/// The holiday data: part of the app, so it works without a connection. Newer data is only fetched when the user asks
/// for it, always for all countries at once, and is then kept on this Mac.
@MainActor
enum HolidayStore {
    private static let feed = URL(string: "https://raw.githubusercontent.com/\(AppUpdater.repository)/main/Sources/ProjeMAC/Resources/Holidays.json")!
    private static let maxSize = 20 * 1024 * 1024
    private static var loaded: HolidayCatalog?
    private static var cacheFile: URL { CompanyProfileStore().folder.appending(path: "Holidays.json") }
    private static var bundledFile: URL? {
        Bundle.main.url(forResource: "Holidays", withExtension: "json") ?? Bundle.module.url(forResource: "Holidays", withExtension: "json")
    }

    static func catalog() throws -> HolidayCatalog {
        if let loaded { return loaded }
        let catalog = try read(bundled: bundledFile, cache: cacheFile)
        loaded = catalog
        return catalog
    }

    /// The same away from the main thread, for the first time a window needs it.
    static func load() async throws -> HolidayCatalog {
        if let loaded { return loaded }
        let (bundled, cache) = (bundledFile, cacheFile)
        let catalog = try await Task.detached { try read(bundled: bundled, cache: cache) }.value
        loaded = catalog
        return catalog
    }

    /// The newer one of the two. A damaged or outdated cache does not matter.
    nonisolated static func read(bundled: URL?, cache: URL) throws -> HolidayCatalog {
        guard let bundled else { throw UserError(L("Tatil verileri okunamadı."), detail: "holidays: no file in the bundle") }
        let own = try HolidayCatalog(data: try Data(contentsOf: bundled))
        guard let data = try? Data(contentsOf: cache), let newer = try? HolidayCatalog(data: data), newer.generated > own.generated else { return own }
        return newer
    }

    /// False when there is nothing newer.
    static func update() async throws -> Bool {
        let current = try await load()
        let session = AppUpdater.session(limit: 60)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(from: feed, delegate: TrustedRedirects())
        try AppUpdater.requireSuccess(response)
        guard data.count <= maxSize else { throw UserError(L("Tatil verileri okunamadı."), detail: "holidays: \(data.count) bytes") }
        let new = try await Task.detached { try HolidayCatalog(data: data) }.value
        guard new.generated > current.generated else { return false }
        try FileManager.default.createDirectory(at: cacheFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: cacheFile, options: .atomic)
        loaded = new
        return true
    }
}
