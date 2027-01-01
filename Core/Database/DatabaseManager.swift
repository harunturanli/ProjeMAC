import Foundation
import GRDB

public final class DatabaseManager: Sendable {
    public let dbWriter: any DatabaseWriter
    public let fileURL: URL?
    /// Kept until nobody uses the database any more
    private let folder: TemporaryFolder?

    /// `folder` is the one the file lies in, when it goes away with the database.
    public init(fileURL: URL, in folder: TemporaryFolder? = nil) throws {
        self.folder = folder
        var config = Configuration()
        config.foreignKeysEnabled = true
        config.prepareDatabase { db in
            // Functions named in the tables of a file are not run unless they are harmless
            try db.execute(sql: "PRAGMA trusted_schema = OFF;")
            try db.execute(sql: "PRAGMA journal_mode = WAL;")
            try db.execute(sql: "PRAGMA synchronous = NORMAL;")
        }

        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let pool = try DatabasePool(path: fileURL.path, configuration: config)
        self.dbWriter = pool
        self.fileURL = fileURL
        try pool.read(ProjectFileCheck.checkSchema)
        try Self.migrator.migrate(pool)
        try pool.read(ProjectFileCheck.checkValues)
    }

    public init(inMemory: Bool = true) throws {
        var config = Configuration()
        config.foreignKeysEnabled = true
        let queue = try DatabaseQueue(configuration: config)
        self.dbWriter = queue
        self.fileURL = nil
        folder = nil
        try Self.migrator.migrate(queue)
    }

    /// Number of steps that have led to the present tables
    public static var schemaVersion: Int { migrator.migrations.count }

    public static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        V1_InitialSchema.register(in: &migrator)
        V2_CustomerName.register(in: &migrator)
        V3_ProjectLogos.register(in: &migrator)
        V4_ProjectRegions.register(in: &migrator)
        return migrator
    }

    public func read<T: Sendable>(_ block: @Sendable (Database) throws -> T) throws -> T {
        try dbWriter.read(block)
    }

    public func write<T: Sendable>(_ block: @Sendable (Database) throws -> T) throws -> T {
        try dbWriter.write(block)
    }

    public func exportSnapshot(to destinationURL: URL) throws {
        let dest = try DatabaseQueue(path: destinationURL.path)
        try dbWriter.backup(to: dest)
    }
}
