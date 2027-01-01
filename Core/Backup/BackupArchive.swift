import CommonCrypto
import CryptoKit
import Foundation
import GRDB

/// What a backup contains. It is part of the file and, with a password, encrypted like everything else.
public struct BackupManifest: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        /// Kinds this version does not know are ignored
        public static let project = "project"
        public static let companyLogo = "companyLogo"

        public var kind: String
        public var name: String
        /// Where the file was, for the person who restores it; never used as a place to write to
        public var folder: String?
        public var size: Int
        public var sha256: String
        public var projectName: String?
        public var taskCount: Int?
    }

    public var schemaVersion: Int
    public var appVersion: String
    public var appBuild: String
    public var createdAt: Date
    public var settings: BackupSettings
    public var entries: [Entry]
}

/// The preferences that make sense on another Mac. Numbers, dates and money follow the language.
public struct BackupSettings: Codable, Equatable, Sendable {
    public var language: String?
    public var appearance: String?
    public var checksForUpdates: Bool?
    public var companyName: String?

    public init(language: String? = nil, appearance: String? = nil, checksForUpdates: Bool? = nil, companyName: String? = nil) {
        self.language = language
        self.appearance = appearance
        self.checksForUpdates = checksForUpdates
        self.companyName = companyName
    }
}

public enum BackupError: UserFacingError, Equatable {
    case notABackup
    case damaged
    case newerVersion
    case needsPassword
    case wrongPassword
    case unusableProject(String)
    case unreadable(String, reason: String)

    public var errorDescription: String? {
        switch self {
        case .notABackup: L("Bu dosya bir ProjeMAC yedeği değil.")
        case .damaged: L("Yedek dosyası eksik ya da bozuk. Hiçbir şey değiştirilmedi.")
        case .newerVersion: L("Bu yedek ProjeMAC'in daha yeni bir sürümüyle alınmış. Önce uygulamayı güncelleyin.")
        case .needsPassword: L("Bu yedek parola ile korunuyor.")
        case .wrongPassword: L("Parola yanlış.")
        case .unusableProject(let name): L("“\(name)” geçerli bir proje dosyası değil.")
        case .unreadable(let name, let reason): L("“\(name)” okunamadı: \(reason)")
        }
    }
}

/// One project or other file on its way into a backup.
public struct BackupSource: Sendable {
    public enum Content: Sendable {
        case data(Data)
        /// Read only when it is its turn
        case file(URL)
    }

    let kind: String
    let name: String
    let folder: String?
    let content: Content

    public static func project(name: String, folder: String?, content: Content) -> BackupSource {
        BackupSource(kind: BackupManifest.Entry.project, name: BackupArchive.safeName(name), folder: folder, content: content)
    }

    public static func companyLogo(_ data: Data) -> BackupSource {
        BackupSource(kind: BackupManifest.Entry.companyLogo, name: "CompanyLogo.png", folder: nil, content: .data(data))
    }

    fileprivate func read() throws -> Data {
        switch content {
        case .data(let data): return data
        case .file(let url):
            // Waits for a program that is just writing the file
            var result: Result<Data, any Error> = .failure(CocoaError(.fileReadUnknown))
            var problem: NSError?
            NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: &problem) { place in
                result = Result { try Data(contentsOf: place) }
            }
            if let problem { throw problem }
            return try result.get()
        }
    }
}

/// A backup in one file: a signature, a short readable header, the contents and a checksum over all of it.
/// The contents are the manifest followed by the files in its order. There are no paths in it that could lead out of
/// the folder the user chooses.
public enum BackupArchive {
    public static let fileExtension = "projemacbackup"
    /// Raised only when older versions could no longer read the file
    static let formatVersion = 1
    private static let signature = Data("PROJEMACBACKUP\n".utf8)
    private static let iterations = 600_000
    private static let chunkSize = 4 * 1024 * 1024
    private static let tagSize = 16

    private struct Header: Codable {
        var format: Int
        var isEncrypted: Bool
        var salt: Data?
        var iterations: Int?
    }

    // MARK: Writing

    public struct Output: Sendable {
        public let data: Data
        public let manifest: BackupManifest
        /// Only with `skipsUnreadable`
        public let skipped: [String]
    }

    public static func make(
        _ sources: [BackupSource], settings: BackupSettings, appVersion: String, appBuild: String, password: String? = nil,
        skipsUnreadable: Bool = false, date: Date = Date(), progress: (Double) -> Void = { _ in }
    ) throws -> Output {
        var files = Data()
        var entries: [BackupManifest.Entry] = []
        var skipped: [String] = []
        for (i, source) in sources.enumerated() {
            try Task.checkCancellation()
            do {
                let data = try source.read()
                var entry = BackupManifest.Entry(
                    kind: source.kind, name: source.name, folder: source.folder, size: data.count, sha256: digest(data)
                )
                if source.kind == BackupManifest.Entry.project {
                    let project = try inspect(data, name: source.name)
                    entry.projectName = project.name
                    entry.taskCount = project.taskCount
                }
                files.append(data)
                entries.append(entry)
            } catch {
                guard skipsUnreadable else {
                    throw error as? BackupError ?? BackupError.unreadable(source.name, reason: UserMessage.text(for: error))
                }
                skipped.append(source.name)
            }
            progress(Double(i + 1) / Double(sources.count) * 0.8)
        }
        let manifest = BackupManifest(
            // The file holds whole seconds; with more here, what is read back would never be equal
            schemaVersion: DatabaseManager.schemaVersion, appVersion: appVersion, appBuild: appBuild,
            createdAt: Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down)),
            settings: settings, entries: entries
        )
        let list = try encoder.encode(manifest)
        var contents = length(list.count)
        contents.append(list)
        contents.append(files)

        var header = Header(format: formatVersion, isEncrypted: false)
        if password != nil {
            header.isEncrypted = true
            header.salt = Data((0..<16).map { _ in UInt8.random(in: .min ... .max) })
            header.iterations = iterations
        }
        let start = try encoder.encode(header)
        if let password, let salt = header.salt {
            let key = try deriveKey(password, salt: salt, iterations: iterations)
            contents = try seal(contents, key: key, header: start)
        }
        var data = signature
        data.append(length(start.count))
        data.append(start)
        data.append(contents)
        data.append(Data(SHA256.hash(data: data)))
        progress(1)
        return Output(data: data, manifest: manifest, skipped: skipped)
    }

    /// Writes a backup and reads it back under another name first, so that an older one is only replaced by a good one.
    public static func write(_ output: Output, to url: URL, password: String? = nil, progress: (Double) -> Void = { _ in }) throws {
        let fm = FileManager.default
        let folder = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true)
        defer { try? fm.removeItem(at: folder) }
        let draft = folder.appendingPathComponent(url.lastPathComponent)
        try output.data.write(to: draft)
        let check = try read(try Data(contentsOf: draft), password: password, progress: progress)
        guard check.manifest == output.manifest else { throw BackupError.damaged }
        try Task.checkCancellation()
        if fm.fileExists(atPath: url.path) {
            _ = try fm.replaceItemAt(url, withItemAt: draft)
        } else {
            try fm.moveItem(at: draft, to: url)
        }
    }

    // MARK: Reading

    /// Everything in a backup, already checked.
    public struct Contents: Sendable {
        public let manifest: BackupManifest
        public let projects: [(entry: BackupManifest.Entry, data: Data)]
        public let companyLogo: Data?
    }

    public static func isEncrypted(_ data: Data) throws -> Bool { try split(data).header.isEncrypted }

    /// Nothing is written anywhere except for copies that are checked in the temporary folder.
    public static func read(_ data: Data, password: String? = nil, progress: (Double) -> Void = { _ in }) throws -> Contents {
        let parts = try split(data)
        guard Data(SHA256.hash(data: data.dropLast(SHA256.Digest.byteCount))) == data.suffix(SHA256.Digest.byteCount) else {
            throw BackupError.damaged
        }
        progress(0.1)
        var contents = parts.contents
        if parts.header.isEncrypted {
            guard let password else { throw BackupError.needsPassword }
            guard let salt = parts.header.salt, let rounds = parts.header.iterations, salt.count >= 16, (10_000...10_000_000).contains(rounds) else {
                throw BackupError.damaged
            }
            contents = try open(contents, key: deriveKey(password, salt: salt, iterations: rounds), header: parts.rawHeader)
        }
        progress(0.3)

        var rest = contents
        guard let size = takeLength(&rest), size <= rest.count, let manifest = try? decoder.decode(BackupManifest.self, from: rest.prefix(size)) else {
            throw BackupError.damaged
        }
        guard manifest.schemaVersion <= DatabaseManager.schemaVersion else { throw BackupError.newerVersion }
        rest = rest.dropFirst(size)
        var projects: [(entry: BackupManifest.Entry, data: Data)] = []
        var logo: Data?
        for (i, entry) in manifest.entries.enumerated() {
            try Task.checkCancellation()
            guard entry.size >= 0, entry.size <= rest.count else { throw BackupError.damaged }
            let file = Data(rest.prefix(entry.size))
            rest = rest.dropFirst(entry.size)
            guard digest(file) == entry.sha256 else { throw BackupError.damaged }
            switch entry.kind {
            case BackupManifest.Entry.project:
                // Names are written in this form, so any other one was put there by somebody else
                guard entry.name == safeName(entry.name) else { throw BackupError.damaged }
                _ = try inspect(file, name: entry.name)
                projects.append((entry, file))
            case BackupManifest.Entry.companyLogo:
                guard file.count <= LogoImage.maxFileSize, let image = LogoImage.png(from: file) else { throw BackupError.damaged }
                logo = image
            default:
                break
            }
            progress(0.3 + 0.7 * Double(i + 1) / Double(manifest.entries.count))
        }
        guard rest.isEmpty else { throw BackupError.damaged }
        return Contents(manifest: manifest, projects: projects, companyLogo: logo)
    }

    private static func split(_ data: Data) throws -> (header: Header, rawHeader: Data, contents: Data) {
        guard data.starts(with: signature) else { throw BackupError.notABackup }
        var rest = data.dropFirst(signature.count)
        guard let size = takeLength(&rest), size <= 64 * 1024, rest.count > size + SHA256.Digest.byteCount else { throw BackupError.damaged }
        let raw = Data(rest.prefix(size))
        // Read on its own first: a newer format may have another header
        struct Version: Decodable { let format: Int }
        guard let version = try? decoder.decode(Version.self, from: raw) else { throw BackupError.damaged }
        guard version.format <= formatVersion else { throw BackupError.newerVersion }
        guard let header = try? decoder.decode(Header.self, from: raw) else { throw BackupError.damaged }
        return (header, raw, rest.dropFirst(size).dropLast(SHA256.Digest.byteCount))
    }

    // MARK: Files

    /// A file name without any way out of its folder, ending in `.mproj`.
    static func safeName(_ raw: String) -> String {
        var name = String(String.UnicodeScalarView(raw.precomposedStringWithCanonicalMapping.unicodeScalars.map {
            "/:\\".unicodeScalars.contains($0) || CharacterSet.controlCharacters.contains($0) ? "-" : $0
        }))
        if name.lowercased().hasSuffix(".mproj") { name.removeLast(6) }
        name = name.trimmingCharacters(in: CharacterSet(charactersIn: ".").union(.whitespacesAndNewlines))
        while name.utf8.count > 200 { name.removeLast() }
        name = name.trimmingCharacters(in: CharacterSet(charactersIn: ".").union(.whitespacesAndNewlines))
        return (name.isEmpty ? "ProjeMAC" : name) + ".mproj"
    }

    /// Opens a copy, which also shows that this version can bring it up to date. The file itself stays as it is.
    static func inspect(_ data: Data, name: String) throws -> (name: String, taskCount: Int) {
        guard data.starts(with: Data("SQLite format 3\0".utf8)) else { throw BackupError.unusableProject(name) }
        let folder = try TemporaryFolder()
        let file = try folder.makeFile("project.mproj", contents: data)
        do {
            let database = try DatabaseManager(fileURL: file, in: folder)
            let result = try database.read { db -> (String, Int)? in
                guard try String.fetchOne(db, sql: "PRAGMA quick_check(1)") == "ok", let project = try Project.fetchOne(db) else { return nil }
                return (project.name, try TaskItem.fetchCount(db))
            }
            guard let result else { throw BackupError.unusableProject(name) }
            return result
        } catch let error as DatabaseError where error.resultCode != .SQLITE_FULL {
            throw BackupError.unusableProject(name)
        }
    }

    static func digest(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }

    // MARK: Encryption

    private static func deriveKey(_ password: String, salt: Data, iterations: Int) throws -> SymmetricKey {
        // The same letters can be typed in two forms on different keyboards
        let letters = Array(password.precomposedStringWithCanonicalMapping.utf8).map { CChar(bitPattern: $0) }
        var key = [UInt8](repeating: 0, count: 32)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), letters, letters.count, [UInt8](salt), salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(iterations), &key, key.count
        )
        guard status == Int32(kCCSuccess) else { throw CocoaError(.coderInvalidValue) }
        return SymmetricKey(data: key)
    }

    /// AES-256-GCM in pieces. The key belongs to this file alone, so counting is enough for the nonces; number and
    /// end mark keep pieces from being moved, left out or cut off.
    private static func seal(_ data: Data, key: SymmetricKey, header: Data) throws -> Data {
        var result = Data()
        var rest = data[...]
        var number: UInt64 = 0
        repeat {
            let piece = rest.prefix(chunkSize)
            rest = rest.dropFirst(piece.count)
            let box = try AES.GCM.seal(piece, using: key, nonce: nonce(number), authenticating: header + [rest.isEmpty ? 1 : 0])
            result.append(box.ciphertext)
            result.append(box.tag)
            number += 1
        } while !rest.isEmpty
        return result
    }

    private static func open(_ data: Data, key: SymmetricKey, header: Data) throws -> Data {
        var result = Data()
        var rest = data[...]
        var number: UInt64 = 0
        repeat {
            let piece = rest.prefix(chunkSize + tagSize)
            rest = rest.dropFirst(piece.count)
            guard piece.count >= tagSize else { throw BackupError.damaged }
            do {
                let box = try AES.GCM.SealedBox(nonce: nonce(number), ciphertext: piece.dropLast(tagSize), tag: piece.suffix(tagSize))
                result.append(try AES.GCM.open(box, using: key, authenticating: header + [rest.isEmpty ? 1 : 0]))
            } catch {
                // The checksum was right, so the first piece only fails for another password
                throw number == 0 ? BackupError.wrongPassword : BackupError.damaged
            }
            number += 1
        } while !rest.isEmpty
        return result
    }

    private static func nonce(_ number: UInt64) throws -> AES.GCM.Nonce {
        try AES.GCM.Nonce(data: Data(count: 4) + withUnsafeBytes(of: number.bigEndian) { Data($0) })
    }

    // MARK: Encoding

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private static func length(_ value: Int) -> Data { withUnsafeBytes(of: UInt32(value).littleEndian) { Data($0) } }

    private static func takeLength(_ data: inout Data) -> Int? {
        guard data.count >= 4 else { return nil }
        let value = data.prefix(4).reversed().reduce(0) { $0 << 8 | Int($1) }
        data = data.dropFirst(4)
        return value
    }
}
