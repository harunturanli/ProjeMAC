import Foundation
import PDFKit
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Müşteri Çıktısı", .serialized)
@MainActor
struct CustomerExportTests {
    /// Her iç bilgi, çıktıda aranabilecek ayırt edici bir değer taşır.
    private func project() async throws -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.loadSmallProject()
        await settle(vm)
        for i in vm.tasks.indices { vm.tasks[i].notes = "GİZLİNOT" }
        vm.tasks[1].fixedCost = 98_765.43
        vm.resources[0].name = "PAHALIUZMAN"
        vm.resources[0].standardRate = 7_777.77
        vm.updateLeaves(of: vm.resources[0].id, [CalendarException(calendarId: "", name: "ÖZELİZİN", startDate: 1_799_020_800, endDate: 1_799_107_199)])
        await settle(vm)
        await vm.rescheduleAndPersist()
        #expect(vm.tasks[1].calculatedCost > 0 && vm.tasks.contains { $0.isCritical })
        return vm
    }

    private func save(_ vm: ProjectViewModel, _ format: CustomerExport.Format) throws -> Data {
        var data = Data()
        try withTemporaryFile(Data(), ext: format.rawValue) { url in
            try withSavePanelReturning(url) { vm.exportForCustomerDialog(format) }
            data = try Data(contentsOf: url)
        }
        #expect(!data.isEmpty && vm.toastMessage?.hasPrefix("Müşteri çıktısı hazır") == true)
        return data
    }

    @Test("CSV, Excel, XML ve PDF hiçbir iç bilgi içermez ama tüm görevleri içerir", arguments: [CustomerExport.Format.csv, .xlsx, .xml, .pdf])
    func noInternals(format: CustomerExport.Format) async throws {
        let vm = try await project()
        vm.filterMode = .critical // ekrandaki filtre müşteri çıktısından görev eksiltmemeli
        let before = vm.tasks
        let data = try save(vm, format)
        let text = format == .pdf ? try #require(PDFDocument(data: data)?.string) : String(decoding: data, as: UTF8.self)
        for secret in ["98765", "98.765", "GİZLİNOT", "PAHALIUZMAN", "7777", "ÖZELİZİN", "Maliyet", "Cost", "Rate>", "<Resource>", "<Assignment>", "<Critical>1"] {
            #expect(!text.contains(secret), "\(format.rawValue) içinde \(secret) var")
        }
        for task in vm.tasks { #expect(text.contains(task.name), "\(task.name) eksik") }
        #expect(vm.tasks == before, "Dışa aktarma projeyi değiştirmemeli")
    }

    private func saveDashboard(_ vm: ProjectViewModel, _ format: CustomerExport.Format) throws -> Data {
        var data = Data()
        try withTemporaryFile(Data(), ext: format.rawValue) { url in
            try withSavePanelReturning(url) { vm.exportDashboardForCustomerDialog(format) }
            data = try Data(contentsOf: url)
        }
        #expect(!data.isEmpty && vm.toastMessage?.hasPrefix("Müşteri çıktısı hazır") == true)
        return data
    }

    @Test("Durum Özeti PDF'i tek A4 sayfadır ve hiçbir iç bilgi içermez", arguments: [false, true])
    func dashboardHasNoInternals(withBaseline: Bool) async throws {
        let vm = try await project()
        if withBaseline {
            vm.captureBaseline0()
            vm.updateTaskDuration(id: vm.tasks[1].id, text: "9g")
            await settle(vm)
        }
        vm.companyStore = CompanyProfileStore(defaults: try #require(UserDefaults(suiteName: "ProjeMAC-Test-Letterhead")), folder: URL(fileURLWithPath: "/dev/null/yok"))
        vm.project.customerName = "Örnek Müşteri Ltd."
        let before = vm.tasks
        let pdf = try #require(PDFDocument(data: saveDashboard(vm, .pdf)))
        #expect(pdf.pageCount == 1 && pdf.page(at: 0)?.bounds(for: .mediaBox).size == CGSize(width: 595, height: 842))
        let text = try #require(pdf.string)
        for secret in ["98.765", "₺", "GİZLİNOT", "PAHALIUZMAN", "ÖZELİZİN", "Maliyet", "Kaynak", "Kritik", "izinli", "Baseline", "baseline"] {
            #expect(!text.contains(secret), "Durum Özeti içinde \(secret) var")
        }
        for wanted in [vm.project.name, "Örnek Müşteri Ltd.", "Tamamlanma", "Kilometre Taşları", withBaseline ? "İlk plan" : "takvime", "Bitiş", "Kilometre taşları dahil"] + vm.tasks.filter({ $0.taskType != .task }).map(\.name) {
            #expect(text.contains(wanted), "\(wanted) eksik")
        }
        #expect(vm.tasks == before)
    }

    @Test("Durum Özeti uygulama karanlık moddayken de açık renktedir")
    func dashboardIsAlwaysLight() async throws {
        let vm = try await project()
        let old = NSApplication.shared.appearance
        defer { NSApp.appearance = old }
        func darkShare(_ name: NSAppearance.Name) throws -> Double {
            NSApp.appearance = NSAppearance(named: name)
            let rep = try #require(NSBitmapImageRep(data: saveDashboard(vm, .png)))
            #expect(rep.pixelsWide == 1600)
            var dark = 0, all = 0
            for x in stride(from: 0, to: rep.pixelsWide, by: 9) {
                for y in stride(from: 0, to: rep.pixelsHigh, by: 9) {
                    all += 1
                    if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB), c.brightnessComponent < 0.4 { dark += 1 }
                }
            }
            return Double(dark) / Double(all)
        }
        let light = try darkShare(.aqua), dark = try darkShare(.darkAqua)
        #expect(light < 0.1 && abs(light - dark) < 0.005, "\(light) / \(dark)")
    }

    @Test("Normal çıktılar maliyeti içermeye devam eder")
    func internalExportsKeepCosts() async throws {
        let vm = try await project()
        let csv = String(decoding: SpreadsheetIO.exportCSV(project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies), as: UTF8.self)
        #expect(csv.contains(";Sabit Maliyet") && csv.contains(";98765.43"))
        let xml = MSPDIXMLExporter.exportXML(project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies, resources: vm.resources, assignments: vm.assignments)
        #expect(xml.contains("<FixedCost>98765.43</FixedCost>") && xml.contains("7777.77") && XMLParser(data: Data(xml.utf8)).parse())
    }

    @Test("Müşteri XML'i geri okununca tarihler, süreler ve bağlar aynıdır; CSV sütunları tutarlıdır")
    func planIsIntact() async throws {
        let vm = try await project()
        let bundle = try MSPDIXMLImporter.importXML(data: save(vm, .xml))
        #expect(bundle.tasks.map(\.startDate) == vm.tasks.map(\.startDate) && bundle.tasks.map(\.endDate) == vm.tasks.map(\.endDate))
        #expect(bundle.tasks.map(\.percentComplete) == vm.tasks.map(\.percentComplete) && bundle.dependencies.count == vm.dependencies.count)
        #expect(bundle.resources.isEmpty && bundle.assignments.isEmpty)
        let lines = String(decoding: try save(vm, .csv), as: UTF8.self).components(separatedBy: "\r\n")
        #expect(lines.count == vm.tasks.count + 1 && Set(lines.map { $0.components(separatedBy: ";").count }) == [9])
    }

    @Test("PNG'de kritik yol rengi yoktur")
    func pngHasNoCriticalPath() async throws {
        let vm = try await project()
        vm.tasks.removeAll { $0.taskType == .milestone } // kilometre taşları da kırmızı
        func redPixels(_ data: Data) throws -> Int {
            let rep = try #require(NSBitmapImageRep(data: data))
            var count = 0
            for x in stride(from: rep.pixelsWide / 2, to: rep.pixelsWide, by: 6) {
                for y in stride(from: 0, to: rep.pixelsHigh, by: 6) {
                    if let c = rep.colorAt(x: x, y: y), c.redComponent > 0.7, c.blueComponent < 0.5 { count += 1 }
                }
            }
            return count
        }
        #expect(try redPixels(PDFExportEngine.exportPNG(project: vm.project, tasks: vm.tasks)) > 0)
        #expect(try redPixels(save(vm, .png)) == 0)
    }

    @Test("Boş projede dosya yazılmaz")
    func emptyProject() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.exportForCustomerDialog(.pdf) // pencere açılsaydı test takılırdı
        #expect(vm.toastMessage?.contains("önce görev ekleyin") == true)
        vm.toastMessage = nil
        vm.exportDashboardForCustomerDialog(.pdf)
        #expect(vm.toastMessage?.contains("önce görev ekleyin") == true)
    }
}
