import AppKit
import Foundation
import GRDB
import PDFKit
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Müşteri Anteti", .serialized)
@MainActor
struct LetterheadTests {
    private let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

    /// Üst yarısı yeşil, alt yarısı mor: hem varlığı hem yönü görülebilir.
    private func logo(_ width: Int, _ height: Int) throws -> Data {
        let ctx = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        ctx.setFillColor(CGColor(red: 0.6, green: 0, blue: 0.8, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
        ctx.setFillColor(CGColor(red: 0, green: 0.7, blue: 0.2, alpha: 1))
        ctx.fill(CGRect(x: 0, y: height / 2, width: width, height: height - height / 2))
        let image = try #require(ctx.makeImage())
        return try #require(LogoImage.png(from: image))
    }

    private func store() -> (store: CompanyProfileStore, clean: () -> Void) {
        let name = "ProjeMAC-Test-Letterhead" // sabit ad: her çalıştırma yeni bir tercih dosyası bırakmasın
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        return (CompanyProfileStore(defaults: UserDefaults(suiteName: name)!, folder: folder), {
            UserDefaults.standard.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: folder)
        })
    }

    /// Yeşil ve mor piksellerin kapladığı alanlar
    private func logoArea(_ rep: NSBitmapImageRep) -> (green: CGRect, purple: CGRect) {
        var green = CGRect.null, purple = CGRect.null
        for x in stride(from: 0, to: rep.pixelsWide, by: 2) {
            for y in stride(from: 0, to: min(rep.pixelsHigh, 260), by: 2) {
                guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                let box = CGRect(x: x, y: y, width: 2, height: 2)
                if c.greenComponent > 0.55, c.redComponent < 0.35, c.blueComponent < 0.45 { green = green.union(box) }
                if c.redComponent > 0.3, c.greenComponent < 0.45, c.blueComponent > 0.55 { purple = purple.union(box) }
            }
        }
        return (green, purple)
    }

    private func bitmap(_ page: PDFPage) throws -> NSBitmapImageRep {
        let size = page.bounds(for: .mediaBox).size
        // Sabit renk uzayı: sonuç, testin çalıştığı ekranın renk profiline bağlı olmasın
        let ctx = try #require(CGContext(
            data: nil, width: Int(size.width * 2), height: Int(size.height * 2), bitsPerComponent: 8, bytesPerRow: 0,
            space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        ctx.scaleBy(x: 2, y: 2)
        page.draw(with: .mediaBox, to: ctx)
        return NSBitmapImageRep(cgImage: try #require(ctx.makeImage()))
    }

    @Test("Firma, müşteri ve logo PDF'in her sayfasında görünür; hiçbir görev kaybolmaz")
    func everyPage() throws {
        let tasks = (1...100).map { TaskItem(projectId: "p", name: "Görev-\($0)-son", startDate: Fixture.monday, endDate: Fixture.monday + 86_400) }
        let project = Project(name: "Köprü", startDate: Fixture.monday, defaultCalendarId: "c")
        let head = Letterhead(companyName: "Işık Yazılım A.Ş.", customerName: "Örnek Müşteri Ltd.", logo: try logo(400, 200))
        let data = try PDFExportEngine.exportPDF(project: project, tasks: tasks, letterhead: head)
        let pdf = try #require(PDFDocument(data: data))
        #expect(pdf.pageCount > 3)
        for i in 0..<pdf.pageCount {
            let page = try #require(pdf.page(at: i))
            let text = page.string ?? ""
            #expect(text.contains("Işık Yazılım A.Ş.") && text.contains("Örnek Müşteri Ltd.") && text.contains("Köprü"))
            let area = logoArea(try bitmap(page))
            #expect(!area.green.isNull && !area.purple.isNull && area.green.maxY <= area.purple.minY + 4, "Logo ters ya da yok (sayfa \(i + 1))")
            #expect(area.green.minX >= 60 && area.purple.maxY < 145, "Logo antet alanının dışına taşıyor: \(area)")
        }
        let all = pdf.string ?? ""
        for task in tasks { #expect(all.contains(task.name)) }
    }

    @Test("Çok geniş, çok uzun ve küçük logolar orantılı sığar", arguments: [(2000, 100), (100, 2000), (20, 10)])
    func proportions(size: (Int, Int)) throws {
        let png = try PDFExportEngine.exportPNG(
            project: Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c"), tasks: [],
            letterhead: Letterhead(companyName: "F", logo: logo(size.0, size.1))
        )
        let area = logoArea(try #require(NSBitmapImageRep(data: png)))
        let box = area.green.union(area.purple)
        #expect(box.width <= 344 && box.height <= 76 && box.minY >= 52, "\(box)")
        if size.0 != 100 { #expect(abs(box.width / box.height - CGFloat(size.0) / CGFloat(size.1)) < CGFloat(size.0) / CGFloat(size.1) * 0.2, "\(box)") }
    }

    @Test("Bilgi girilmemişse çıktı eskisi gibidir; uzun adlar üst üste binmez")
    func emptyAndLong() throws {
        let project = Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c")
        #expect(try PDFExportEngine.exportPNG(project: project, tasks: []) == PDFExportEngine.exportPNG(project: project, tasks: [], letterhead: Letterhead()))
        let long = String(repeating: "Uzun Ad ", count: 40)
        let data = try PDFExportEngine.exportPDF(project: project, tasks: [], letterhead: Letterhead(companyName: long, customerName: long))
        let pdf = try #require(PDFDocument(data: data))
        let page = try #require(pdf.page(at: 0))
        let words = pdf.findString("Uzun", withOptions: []).map { $0.bounds(for: page) }
        #expect(words.count > 4 && words.count < 80, "İki ad da kısaltılmalı")
        for (i, a) in words.enumerated() {
            #expect(a.minX >= 30 && a.maxX <= 812, "Sayfa kenarını aşıyor: \(a)")
            #expect(!words.dropFirst(i + 1).contains { $0.insetBy(dx: 1, dy: 1).intersects(a) }, "Adlar üst üste: \(a)")
        }
    }

    @Test("Müşteri logosu sağda, firma logosu solda durur ve adlarla üst üste binmez", arguments: [true, false])
    func bothLogos(withNames: Bool) throws {
        let png = try PDFExportEngine.exportPNG(
            project: Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c"), tasks: [],
            letterhead: Letterhead(companyName: withNames ? "F" : "", customerName: withNames ? "M" : "", customerLogo: logo(400, 200))
        )
        let area = logoArea(try #require(NSBitmapImageRep(data: png)))
        let box = area.green.union(area.purple)
        #expect(box.minX > 2200 && box.maxX <= 2506 && box.height <= 76, "\(box)")
        #expect(area.green.maxY <= area.purple.minY + 4, "Müşteri logosu ters")
    }

    @Test("Logolar projeyle saklanır, yedeğe girer, geri alınır; firma adı bütün projelerde kullanılır")
    func storage() async throws {
        let (store, clean) = store()
        defer { clean() }
        let document = ProjectDocument()
        let vm = ProjectViewModel(document: document)
        vm.companyStore = store
        await settle(vm)
        vm.loadSmallProject()
        await settle(vm)
        let company = try logo(300, 100), customer = try logo(100, 100)
        #expect(vm.updateCustomerInfo(
            companyName: "  Işık A.Ş. ", customerName: " Deniz Ltd. ", companyLogo: company, customerLogo: customer, isLogoForNewProjects: false
        ))
        await settle(vm)
        #expect(store.load() == CompanyProfile(name: "Işık A.Ş.", logo: nil), "Logo bu Mac'te kalmamalı")
        let reopened = ProjectViewModel(document: document)
        #expect(reopened.project.customerName == "Deniz Ltd." && reopened.logos == ProjectLogos(company: company, customer: customer))

        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).mproj")
        defer { try? FileManager.default.removeItem(at: copy) }
        try document.database.exportSnapshot(to: copy)
        let restored = try ProjectStateRepository(db: DatabaseManager(fileURL: copy)).fetchLogos(projectId: vm.project.id)
        #expect(restored == vm.logos, "Kopya dosya logoları içermeli")

        try withTemporaryFile(Data(), ext: "pdf") { url in
            try withSavePanelReturning(url) { vm.exportForCustomerDialog(.pdf) }
            let text = try #require(PDFDocument(url: url)?.string)
            #expect(text.contains("Işık A.Ş.") && text.contains("Deniz Ltd."))
        }
        vm.performUndo()
        await settle(vm)
        #expect(vm.project.customerName == nil && vm.logos.customer == nil && vm.logos.company == nil && !vm.tasks.isEmpty)
        vm.performRedo()
        await settle(vm)
        #expect(ProjectViewModel(document: document).logos == ProjectLogos(company: company, customer: customer))
    }

    @Test("Eski proje bu Mac'teki logoyu devralır; bilerek kaldırılan logo geri gelmez")
    func adoption() async throws {
        let (store, clean) = store()
        defer { clean() }
        let company = try logo(300, 100)
        try store.save(CompanyProfile(name: "", logo: company))
        let document = ProjectDocument()
        let vm = ProjectViewModel(document: document)
        vm.companyStore = store
        await settle(vm)
        #expect(vm.logos == ProjectLogos())
        vm.adoptCompanyLogo()
        #expect(vm.logos.company == company && !vm.undoManager.canUndo)
        #expect(vm.updateCustomerInfo(companyName: "", customerName: "", companyLogo: nil, customerLogo: nil, isLogoForNewProjects: false))
        await settle(vm)
        let reopened = ProjectViewModel(document: document)
        reopened.companyStore = store
        reopened.adoptCompanyLogo()
        #expect(reopened.logos.company == nil && store.load().logo == company)
    }

    @Test("Logo kaydedilemezse bildirilir ve proje değişmez")
    func unwritableFolder() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.companyStore = CompanyProfileStore(defaults: store().store.defaults, folder: URL(fileURLWithPath: "/dev/null/yok"))
        #expect(!vm.updateCustomerInfo(
            companyName: "A", customerName: "B", companyLogo: try logo(40, 40), customerLogo: nil, isLogoForNewProjects: true
        ))
        #expect(vm.project.customerName == nil && vm.logos == ProjectLogos())
    }

    @Test("Excel dosyası açılabilir bir pakettir; logolar ancak varsa içindedir", arguments: [true, false])
    func excel(withLogos: Bool) throws {
        let task = TaskItem(projectId: "p", wbsCode: "1", name: "A & B <1>", startDate: Fixture.monday, endDate: Fixture.monday + 86_400)
        let head = withLogos ? Letterhead(companyName: "F", customerName: "M", logo: try logo(400, 200), customerLogo: try logo(100, 200)) : Letterhead()
        let data = ExcelExport.workbook(
            project: Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c"), tasks: [task], dependencies: [], letterhead: head
        )
        try withTemporaryFile(data, ext: "xlsx") { url in
            func unzip(_ arguments: [String]) throws -> (status: Int32, output: Data) {
                let process = Process(), pipe = Pipe()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
                process.arguments = arguments
                process.standardOutput = pipe
                try process.run()
                let output = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                return (process.terminationStatus, output)
            }
            #expect(try unzip(["-t", url.path]).status == 0)
            let names = String(decoding: try unzip(["-Z1", url.path]).output, as: UTF8.self).split(separator: "\n").map(String.init)
            #expect(names.filter { $0.hasSuffix(".png") }.count == (withLogos ? 2 : 0))
            for name in names where !name.hasSuffix(".png") {
                // Köşeli ayraç unzip için kalıp işaretidir
                let pattern = name.replacingOccurrences(of: "[", with: "\\[")
                #expect(XMLParser(data: try unzip(["-p", url.path, pattern]).output).parse(), "\(name)")
            }
            let sheet = String(decoding: try unzip(["-p", url.path, "xl/worksheets/sheet1.xml"]).output, as: UTF8.self)
            #expect(sheet.contains("A &amp; B &lt;1&gt;") && sheet.contains("<drawing") == withLogos)
        }
    }

    @Test("Görsel olmayan, bozuk, çok küçük ve çok büyük dosyalar reddedilir")
    func rejectedLogos() throws {
        func isRejected(_ data: Data, _ ext: String = "png") throws -> Bool {
            var result = false
            try withTemporaryFile(data, ext: ext) { url in
                do { _ = try CompanyProfileStore.logo(from: url) } catch is UserError { result = true }
            }
            return result
        }
        let good = try logo(400, 200)
        #expect(try !isRejected(good) && !isRejected(good, "jpg"), "Uzantı değil içerik önemlidir")
        #expect(try isRejected(Data("metin".utf8)) && isRejected(Data()) && isRejected(good.prefix(good.count / 2)))
        #expect(try isRejected(logo(16, 16)) && isRejected(Data(count: LogoImage.maxFileSize + 1)))
    }

    @Test("PNG, JPEG, SVG ve PDF logo olarak okunur, büyük resim küçültülür, resim olmayan dosya reddedilir")
    func logoFormats() throws {
        func read(_ data: Data, _ ext: String) throws -> NSBitmapImageRep? {
            var result: NSBitmapImageRep?
            try withTemporaryFile(data, ext: ext) { result = (try? CompanyProfileStore.logo(from: $0)).flatMap(NSBitmapImageRep.init(data:)) }
            return result
        }
        let big = try logo(3000, 1500)
        let png = try #require(try read(big, "png"))
        #expect(png.pixelsWide == 1000 && png.pixelsHigh == 500)
        let jpeg = try #require(NSBitmapImageRep(data: big)?.representation(using: .jpeg, properties: [:]))
        #expect(try read(jpeg, "jpg")?.pixelsWide == 1000)
        let svg = try #require(try read(Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"40\" height=\"20\"><rect width=\"40\" height=\"20\" fill=\"#00b233\"/></svg>".utf8), "svg"))
        #expect(svg.pixelsWide >= 1000 && svg.pixelsWide == svg.pixelsHigh * 2)
        let pdf = try PDFExportEngine.exportPDF(project: Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c"), tasks: [])
        #expect(try (read(pdf, "pdf")?.pixelsWide ?? 0) >= 800)
        #expect(try read(Data("metin".utf8), "png") == nil && read(Data(), "png") == nil)
    }

    @Test("Eski dosya açılınca müşteri alanı eklenir, içindekiler korunur")
    func oldFile() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("eski.mproj")
        do {
            let queue = try DatabaseQueue(path: url.path)
            var old = DatabaseMigrator()
            V1_InitialSchema.register(in: &old)
            try old.migrate(queue)
            try queue.write { try $0.execute(sql: "INSERT INTO projects (id, name, start_date, default_calendar_id, created_at, updated_at) VALUES ('p', 'Eski', 1, 'c', 1, 1)") }
        }
        let db = try DatabaseManager(fileURL: url)
        let project = try #require(try TaskRepository(db: db).fetchProject())
        #expect(project.name == "Eski" && project.customerName == nil)
        #expect(try ProjectStateRepository(db: db).fetchLogos(projectId: "p") == ProjectLogos())
    }
}
