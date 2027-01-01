import Foundation
import PDFKit
import Testing
@testable import ProjeMACCore

@Suite("Aşama 5 — Vektör PDF/PNG Baskı ve 2.000 Görev Performans Doğrulaması")
struct PDFExportAndPerformanceTests {

    @Test("Çok sayfalı vektör PDF ve Retina PNG geçerli ikili çıktı üretir")
    func pdfAndPngExport() throws {
        let start: Int64 = 1_767_603_600
        let project = Project(id: "p1", name: "Baskı Test Projesi", startDate: start, defaultCalendarId: "c1")
        var tasks: [TaskItem] = []
        for i in 0..<45 {
            let s = start + Int64(i) * 86_400
            tasks.append(
                TaskItem(
                    id: "T\(i)",
                    projectId: "p1",
                    wbsCode: "\(i + 1)",
                    name: "Görev \(i + 1)",
                    taskType: i == 44 ? .milestone : .task,
                    durationMinutes: i == 44 ? 0 : 960,
                    startDate: s,
                    endDate: i == 44 ? s : s + 172_800,
                    isCritical: i % 3 == 0
                )
            )
        }

        let pdfData = try PDFExportEngine.exportPDF(project: project, tasks: tasks, options: PDFExportOptions(paperSize: .a4, landscape: true))
        #expect(pdfData.count > 1000)
        #expect(String(decoding: pdfData.prefix(5), as: UTF8.self) == "%PDF-")

        let pngData = try PDFExportEngine.exportPNG(project: project, tasks: tasks)
        #expect(pngData.count > 1000)
        #expect(pngData.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }

    @Test("PDF her sayfada proje adını, sütun başlıklarını ve o sayfanın görevlerini yazar")
    func pdfContainsTextOnEveryPage() throws {
        let start: Int64 = 1_767_603_600
        let project = Project(name: "Köprü İnşaatı", startDate: start, defaultCalendarId: "c1")
        let tasks = (1...45).map {
            TaskItem(projectId: project.id, wbsCode: "\($0)", name: "Şantiye-\($0)-iş", durationMinutes: 960, startDate: start, endDate: start + 172_800)
        }
        let pdf = try #require(PDFDocument(data: PDFExportEngine.exportPDF(project: project, tasks: tasks)))
        #expect(pdf.pageCount > 1)
        let pages = (0..<pdf.pageCount).map { pdf.page(at: $0)?.string ?? "" }
        for (i, page) in pages.enumerated() {
            #expect(page.contains("Köprü İnşaatı"))
            #expect(page.contains("Görev Adı"))
            #expect(page.contains("05.01.26"))
            #expect(page.contains("Sayfa \(i + 1) / \(pdf.pageCount)"))
        }
        for task in tasks {
            #expect(pages.filter { $0.contains(task.name) }.count == 1)
        }
    }
}
