import GRDB

public enum V3_ProjectLogos {
    /// Only adds a table, so nothing in the file changes and older versions can still open and save it.
    /// An empty image of the company means that its logo was removed on purpose.
    public static func register(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v3_project_logos") { db in
            try db.execute(sql: """
            CREATE TABLE project_logos (
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                kind TEXT NOT NULL CHECK(kind IN ('company', 'customer')),
                image BLOB NOT NULL,
                PRIMARY KEY(project_id, kind)
            )
            """)
        }
    }
}
