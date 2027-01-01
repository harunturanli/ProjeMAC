import Foundation

/// Files that can be handed to a customer: the whole plan without anything internal, which is costs,
/// rates, resources with their assignments and days off, notes and the critical path.
public enum CustomerExport {
    public enum Format: String, CaseIterable, Identifiable, Sendable {
        case pdf, png, xlsx, csv, xml

        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .pdf: return "PDF"
            case .png: return L("PNG Görsel")
            case .xlsx: return "Excel (XLSX)"
            case .csv: return "Excel (CSV)"
            case .xml: return "MS Project (XML)"
            }
        }
        public var icon: String {
            switch self {
            case .pdf: return "doc.richtext"
            case .png: return "photo"
            case .xlsx: return "tablecells.fill"
            case .csv: return "tablecells"
            case .xml: return "square.and.arrow.up"
            }
        }
    }

    public static func data(
        _ format: Format, project: Project, tasks: [TaskItem], dependencies: [TaskDependency],
        calendar: WorkCalendar?, calendarExceptions: [CalendarException], letterhead: Letterhead = Letterhead(),
        formats: RegionalFormat = RegionalFormat()
    ) throws -> Data {
        // The writers leave costs out as well; this covers fields they may write one day
        let tasks = tasks.map { task in
            var task = task
            task.fixedCost = 0
            task.calculatedCost = 0
            task.notes = nil
            task.isCritical = false
            return task
        }
        switch format {
        case .pdf:
            return try PDFExportEngine.exportPDF(
                project: project, tasks: tasks, options: PDFExportOptions(highlightCritical: false), letterhead: letterhead, formats: formats
            )
        case .png:
            return try PDFExportEngine.exportPNG(project: project, tasks: tasks, highlightCritical: false, letterhead: letterhead, formats: formats)
        case .xlsx:
            return ExcelExport.workbook(
                project: project, tasks: tasks, dependencies: dependencies, letterhead: letterhead, includesCosts: false, formats: formats
            )
        case .csv:
            return SpreadsheetIO.exportCSV(project: project, tasks: tasks, dependencies: dependencies, includesCosts: false, formats: formats)
        case .xml:
            return Data(MSPDIXMLExporter.exportXML(
                project: project, tasks: tasks, dependencies: dependencies, resources: [], assignments: [],
                calendar: calendar, calendarExceptions: calendarExceptions, includesCosts: false
            ).utf8)
        }
    }
}
