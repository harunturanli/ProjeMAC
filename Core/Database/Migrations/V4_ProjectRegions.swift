import GRDB

public enum V4_ProjectRegions {
    /// Only adds a table, so older versions can still open and save the file. Without a row the project follows the
    /// app's language, as it always did.
    public static func register(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v4_project_regions") { db in
            try db.execute(sql: """
            CREATE TABLE project_regions (
                project_id TEXT PRIMARY KEY NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                settings TEXT NOT NULL
            )
            """)
        }
    }
}
