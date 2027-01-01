import Foundation

/// The private folder an open project is worked on in. It disappears with its last user, when the app quits, or at the
/// next start after a crash, so that no readable copies of projects pile up.
public final class TemporaryFolder: Sendable {
    public let url: URL
    /// Held as long as the folder is in use, also against other copies of the app
    private let lock: Int32

    private static let prefix = "ProjeMAC-"
    private static let lockName = ".in-use"

    private final class Registry: @unchecked Sendable {
        private let guardian = NSLock()
        private var folders = Set<URL>()
        func insert(_ url: URL) { guardian.withLock { _ = folders.insert(url) } }
        func remove(_ url: URL) { guardian.withLock { _ = folders.remove(url) } }
        func takeAll() -> Set<URL> { guardian.withLock { defer { folders = [] }; return folders } }
    }

    private static let registry = Registry()

    public init(in parent: URL = FileManager.default.temporaryDirectory) throws {
        url = parent.appendingPathComponent(Self.prefix + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // Created and locked in one step
        lock = open(url.appendingPathComponent(Self.lockName).path, O_CREAT | O_RDWR | O_CLOEXEC | O_EXLOCK | O_NONBLOCK, 0o600)
        Self.registry.insert(url)
    }

    deinit {
        Self.registry.remove(url)
        try? FileManager.default.removeItem(at: url)
        if lock >= 0 { close(lock) }
    }

    /// An empty file only the user can read; SQLite gives its companions the same rights.
    public func makeFile(_ name: String, contents: Data = Data()) throws -> URL {
        let file = url.appendingPathComponent(name)
        guard FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        if !contents.isEmpty {
            let handle = try FileHandle(forWritingTo: file)
            defer { try? handle.close() }
            try handle.write(contentsOf: contents)
        }
        return file
    }

    /// For the end of the app, which does not wait for its objects to go. Everything has been saved by then.
    public static func removeAll() {
        for url in registry.takeAll() { try? FileManager.default.removeItem(at: url) }
    }

    /// What a crash has left behind: only folders with a lock file that nobody holds. Folders without one, such as
    /// those of older versions, may still be in use or belong to somebody else and stay.
    public static func removeAbandoned(in parent: URL) {
        let fm = FileManager.default
        for url in (try? fm.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)) ?? [] {
            let name = url.lastPathComponent
            guard name.hasPrefix(prefix), UUID(uuidString: String(name.dropFirst(prefix.count))) != nil else { continue }
            let file = open(url.appendingPathComponent(lockName).path, O_RDWR | O_CLOEXEC | O_NOFOLLOW)
            guard file >= 0 else { continue }
            defer { close(file) }
            if flock(file, LOCK_EX | LOCK_NB) == 0 { try? fm.removeItem(at: url) }
        }
    }
}
