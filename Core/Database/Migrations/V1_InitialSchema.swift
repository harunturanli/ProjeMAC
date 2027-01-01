import Foundation
import GRDB

public enum V1_InitialSchema {
    public static func register(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v1_initial_schema") { db in
            try db.execute(sql: """
            PRAGMA foreign_keys = ON;

            CREATE TABLE projects (
                id TEXT PRIMARY KEY,
                parent_project_id TEXT REFERENCES projects(id) ON DELETE SET NULL,
                name TEXT NOT NULL,
                description TEXT,
                start_date INTEGER NOT NULL,
                finish_date INTEGER,
                status_date INTEGER,
                default_calendar_id TEXT NOT NULL,
                currency_code TEXT NOT NULL DEFAULT 'TRY',
                hours_per_day INTEGER NOT NULL DEFAULT 8,
                hours_per_week INTEGER NOT NULL DEFAULT 40,
                days_per_month INTEGER NOT NULL DEFAULT 20,
                schedule_from_start INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
            );

            CREATE TABLE calendars (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                name TEXT NOT NULL,
                is_base_calendar INTEGER NOT NULL DEFAULT 1,
                base_calendar_id TEXT REFERENCES calendars(id) ON DELETE SET NULL,
                working_week_json TEXT NOT NULL
            );

            CREATE TABLE calendar_exceptions (
                id TEXT PRIMARY KEY,
                calendar_id TEXT NOT NULL REFERENCES calendars(id) ON DELETE CASCADE,
                name TEXT NOT NULL,
                start_date INTEGER NOT NULL,
                end_date INTEGER NOT NULL,
                is_working INTEGER NOT NULL DEFAULT 0,
                working_intervals_json TEXT
            );

            CREATE TABLE tasks (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                parent_id TEXT REFERENCES tasks(id) ON DELETE CASCADE,
                outline_level INTEGER NOT NULL DEFAULT 0,
                wbs_code TEXT NOT NULL DEFAULT '1',
                sort_order INTEGER NOT NULL DEFAULT 0,
                name TEXT NOT NULL,
                notes TEXT,
                task_type TEXT NOT NULL DEFAULT 'task' CHECK(task_type IN ('task', 'summary', 'milestone')),
                scheduling_mode TEXT NOT NULL DEFAULT 'auto' CHECK(scheduling_mode IN ('auto', 'manual')),

                duration_minutes INTEGER NOT NULL DEFAULT 480,
                start_date INTEGER NOT NULL,
                end_date INTEGER NOT NULL,
                early_start INTEGER,
                early_finish INTEGER,
                late_start INTEGER,
                late_finish INTEGER,
                total_slack_minutes INTEGER NOT NULL DEFAULT 0,
                free_slack_minutes INTEGER NOT NULL DEFAULT 0,
                is_critical INTEGER NOT NULL DEFAULT 0,

                constraint_type TEXT NOT NULL DEFAULT 'ASAP' CHECK(
                    constraint_type IN ('ASAP', 'ALAP', 'MSO', 'MFO', 'SNET', 'SNLT', 'FNET', 'FNLT')
                ),
                constraint_date INTEGER,
                calendar_id TEXT REFERENCES calendars(id) ON DELETE SET NULL,

                percent_complete REAL NOT NULL DEFAULT 0.0 CHECK(percent_complete >= 0 AND percent_complete <= 100),
                actual_start INTEGER,
                actual_finish INTEGER,
                fixed_cost REAL NOT NULL DEFAULT 0.0,
                calculated_cost REAL NOT NULL DEFAULT 0.0,
                actual_cost REAL NOT NULL DEFAULT 0.0,

                optimistic_minutes INTEGER,
                most_likely_minutes INTEGER,
                pessimistic_minutes INTEGER,

                kanban_column TEXT NOT NULL DEFAULT 'todo',
                color_hex TEXT,
                is_collapsed INTEGER NOT NULL DEFAULT 0,

                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
            );

            CREATE INDEX idx_tasks_project_order ON tasks(project_id, sort_order);
            CREATE INDEX idx_tasks_parent ON tasks(parent_id);

            CREATE TABLE dependencies (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                predecessor_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
                successor_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
                type TEXT NOT NULL DEFAULT 'FS' CHECK(type IN ('FS', 'SS', 'FF', 'SF')),
                lag_minutes INTEGER NOT NULL DEFAULT 0,
                UNIQUE(predecessor_id, successor_id)
            );

            CREATE TABLE baselines (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                slot_number INTEGER NOT NULL CHECK(slot_number >= 0 AND slot_number <= 10),
                name TEXT NOT NULL,
                captured_at INTEGER NOT NULL,
                UNIQUE(project_id, slot_number)
            );

            CREATE TABLE baseline_tasks (
                baseline_id TEXT NOT NULL REFERENCES baselines(id) ON DELETE CASCADE,
                task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
                start_date INTEGER NOT NULL,
                end_date INTEGER NOT NULL,
                duration_minutes INTEGER NOT NULL,
                cost REAL NOT NULL DEFAULT 0.0,
                work_minutes INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY(baseline_id, task_id)
            );

            CREATE TABLE resources (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
                name TEXT NOT NULL,
                initials TEXT,
                resource_type TEXT NOT NULL DEFAULT 'work' CHECK(resource_type IN ('work', 'material', 'cost')),
                email TEXT,
                group_name TEXT,
                max_units REAL NOT NULL DEFAULT 1.0,
                standard_rate REAL NOT NULL DEFAULT 0.0,
                overtime_rate REAL NOT NULL DEFAULT 0.0,
                cost_per_use REAL NOT NULL DEFAULT 0.0,
                calendar_id TEXT REFERENCES calendars(id) ON DELETE SET NULL
            );

            CREATE TABLE assignments (
                id TEXT PRIMARY KEY,
                task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
                resource_id TEXT NOT NULL REFERENCES resources(id) ON DELETE CASCADE,
                units REAL NOT NULL DEFAULT 1.0,
                work_minutes INTEGER NOT NULL DEFAULT 0,
                actual_work_minutes INTEGER NOT NULL DEFAULT 0,
                planned_cost REAL NOT NULL DEFAULT 0.0,
                actual_cost REAL NOT NULL DEFAULT 0.0,
                UNIQUE(task_id, resource_id)
            );

            CREATE TABLE task_attachments (
                id TEXT PRIMARY KEY,
                task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
                item_type TEXT NOT NULL CHECK(item_type IN ('risk', 'issue', 'checklist', 'file')),
                title TEXT NOT NULL,
                description TEXT,
                status TEXT NOT NULL DEFAULT 'open',
                severity INTEGER,
                probability INTEGER,
                is_completed INTEGER NOT NULL DEFAULT 0,
                local_file_bookmark BLOB,
                created_at INTEGER NOT NULL
            );
            """)
        }
    }
}
