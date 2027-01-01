import AppKit
import ProjeMACCore
import SwiftUI
import UniformTypeIdentifiers

public extension UTType {
    static var mproj: UTType {
        UTType(exportedAs: "com.projemac.mproj", conformingTo: .data)
    }
}

public final class ProjectDocument: FileDocument, @unchecked Sendable {
    public static var readableContentTypes: [UTType] { [.mproj] }

    public let tempDatabaseURL: URL
    public let database: DatabaseManager
    public var projectId: String

    public convenience init() {
        self.init(creating: { try ProjectTemplateFactory.createEmptyProject(in: $0) })
    }

    init(creating makeProject: (DatabaseManager) throws -> Project) {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProjeMAC-\(UUID().uuidString)", isDirectory: true)
        let dbURL = tmpDir.appendingPathComponent("project.mproj")
        self.tempDatabaseURL = dbURL
        do {
            self.database = try DatabaseManager(fileURL: dbURL)
            let project = try makeProject(database)
            self.projectId = project.id
        } catch {
            Self.quit(after: error)
        }
    }

    /// Without its database there is no project to show. Says why before the app ends.
    private static func quit(after error: any Error) -> Never {
        let reason = UserMessage.text(for: error)
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                let alert = NSAlert()
                alert.alertStyle = .critical
                alert.messageText = L("Yeni proje oluşturulamadı")
                alert.informativeText = reason
                alert.addButton(withTitle: L("Tamam"))
                alert.runModal()
            }
        }
        exit(EXIT_FAILURE)
    }

    public init(configuration: ReadConfiguration) throws {
        do {
            (tempDatabaseURL, database, projectId) = try Self.open(configuration.file.regularFileContents)
        } catch {
            // macOS shows this error itself
            throw UserError(error)
        }
    }

    private static func open(_ contents: Data?) throws -> (URL, DatabaseManager, String) {
        guard let data = contents else { throw CocoaError(.fileReadCorruptFile) }
        try ImportFile.check(data, limit: ImportLimits.maxProjectFile)
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProjeMAC-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        let dbURL = tmpDir.appendingPathComponent("project.mproj")
        try data.write(to: dbURL, options: .atomic)
        let database = try DatabaseManager(fileURL: dbURL)
        let existing = try TaskRepository(db: database).fetchProject()
        return (dbURL, database, try existing?.id ?? ProjectTemplateFactory.createEmptyProject(in: database).id)
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        do { return FileWrapper(regularFileWithContents: try snapshot()) } catch { throw UserError(error) }
    }

    /// The project as it is now, as a complete file.
    func snapshot() throws -> Data {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-export-\(UUID().uuidString).mproj")
        defer { try? FileManager.default.removeItem(at: url) }
        try database.exportSnapshot(to: url)
        return try Data(contentsOf: url)
    }
}
