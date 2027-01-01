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
        do {
            let folder = try TemporaryFolder()
            let dbURL = try folder.makeFile("project.mproj")
            self.tempDatabaseURL = dbURL
            self.database = try DatabaseManager(fileURL: dbURL, in: folder)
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
        // SQLite takes an empty file for a new database, but here it is a project that has lost its contents
        guard let data = contents, !data.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        try ImportFile.check(data, limit: ImportLimits.maxProjectFile)
        let folder = try TemporaryFolder()
        let dbURL = try folder.makeFile("project.mproj", contents: data)
        let database = try DatabaseManager(fileURL: dbURL, in: folder)
        let existing = try TaskRepository(db: database).fetchProject()
        return (dbURL, database, try existing?.id ?? ProjectTemplateFactory.createEmptyProject(in: database).id)
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        do { return FileWrapper(regularFileWithContents: try snapshot()) } catch { throw UserError(error) }
    }

    /// The project as it is now, as a complete file.
    func snapshot() throws -> Data {
        let folder = try TemporaryFolder()
        defer { withExtendedLifetime(folder) {} }
        let url = try folder.makeFile("export.mproj")
        try database.exportSnapshot(to: url)
        return try Data(contentsOf: url)
    }
}
