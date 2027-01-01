import Foundation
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
            fatalError(L("ProjeMAC başlangıç veritabanı oluşturulamadı: \(error)"))
        }
    }

    public init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProjeMAC-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        let dbURL = tmpDir.appendingPathComponent("project.mproj")
        try data.write(to: dbURL, options: .atomic)

        self.tempDatabaseURL = dbURL
        self.database = try DatabaseManager(fileURL: dbURL)
        let repo = TaskRepository(db: database)
        if let existing = try repo.fetchProject() {
            self.projectId = existing.id
        } else {
            self.projectId = try ProjectTemplateFactory.createEmptyProject(in: database).id
        }
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let snapshotURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProjeMAC-export-\(UUID().uuidString).mproj")
        defer { try? FileManager.default.removeItem(at: snapshotURL) }
        try database.exportSnapshot(to: snapshotURL)
        let data = try Data(contentsOf: snapshotURL)
        return FileWrapper(regularFileWithContents: data)
    }
}
