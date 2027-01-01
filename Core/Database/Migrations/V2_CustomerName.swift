import GRDB

public enum V2_CustomerName {
    /// Only adds a column, so older versions can still open and save the file.
    public static func register(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v2_customer_name") { db in
            try db.execute(sql: "ALTER TABLE projects ADD COLUMN customer_name TEXT")
        }
    }
}
