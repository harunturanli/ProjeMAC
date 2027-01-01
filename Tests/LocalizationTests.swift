import Foundation
import GRDB
import PDFKit
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Diller")
@MainActor
struct LocalizationTests {
    nonisolated private static let others: [AppLanguage] = [.english, .german, .french]

    private func translated<T>(_ language: AppLanguage, _ work: () throws -> T) rethrows -> T {
        try AppLanguage.$override.withValue(language, operation: work)
    }

    // MARK: Çeviri tablosu

    /// Koddaki metinler: `isTranslated`, L(…) içinde duranlar için doğrudur.
    private struct Literal { let text: String; let isTranslated: Bool; let place: String; let line: String }

    private func literals() throws -> [Literal] {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var found: [Literal] = []
        for folder in ["Core", "Sources"] {
            let files = FileManager.default.enumerator(at: root.appending(path: folder), includingPropertiesForKeys: nil)
            for case let url as URL in try #require(files) where url.pathExtension == "swift" && url.lastPathComponent != "Translations.swift" {
                let code = Array(try String(contentsOf: url, encoding: .utf8))
                let lines = String(code).components(separatedBy: "\n")
                var line = 0
                /// Kapanan paranteze kadar kod okur; metinlerin içindeki \(…) için kendini yeniden çağırır.
                func readCode(_ start: Int, untilParenthesis: Bool) -> Int {
                    var i = start, depth = 0
                    while i < code.count {
                        if code[i] == "\n" { line += 1 }
                        if code[i] == "/", i + 1 < code.count, code[i + 1] == "/" {
                            while i < code.count, code[i] != "\n" { i += 1 }
                            continue
                        }
                        if code[i] == "#", i + 1 < code.count, code[i + 1] == "\"" { // düzenli ifadeler
                            i += 2
                            while !(code[i] == "\"" && code[i + 1] == "#") { i += 1 }
                            i += 2
                            continue
                        }
                        if code[i] == "\"" { i = readText(i); continue }
                        if untilParenthesis {
                            if code[i] == "(" { depth += 1 }
                            if code[i] == ")" { if depth == 0 { return i + 1 }; depth -= 1 }
                        }
                        i += 1
                    }
                    return i
                }
                func readText(_ start: Int) -> Int {
                    let isBlock = start + 2 < code.count && code[start + 1] == "\"" && code[start + 2] == "\""
                    let isEmpty = isBlock && (start + 3 >= code.count || code[start + 3] != "\n")
                    if isEmpty { return start + 2 }
                    var i = start + (isBlock ? 3 : 1)
                    var text = ""
                    let place = line
                    while true {
                        if code[i] == "\n" { line += 1 }
                        if code[i] == "\\" {
                            if code[i + 1] == "(" { text += "{}"; i = readCode(i + 2, untilParenthesis: true); continue }
                            text += code[i + 1] == "n" ? "\n" : code[i + 1] == "t" ? "\t" : String(code[i + 1])
                            i += 2
                            continue
                        }
                        if code[i] == "\"", !isBlock || (code[i + 1] == "\"" && code[i + 2] == "\"") { break }
                        text.append(code[i])
                        i += 1
                    }
                    found.append(Literal(
                        text: text, isTranslated: start >= 2 && code[start - 1] == "(" && code[start - 2] == "L",
                        place: "\(url.lastPathComponent):\(place + 1)", line: lines[place]
                    ))
                    return i + (isBlock ? 3 : 1)
                }
                _ = readCode(0, untilParenthesis: false)
            }
        }
        return found
    }

    @Test("Koddaki her metin üç dile çevrilmiştir ve sarılmamış Türkçe metin yoktur")
    func everyTextIsTranslated() throws {
        let all = try literals()
        #expect(all.filter(\.isTranslated).count > 600)
        for literal in all where literal.isTranslated {
            #expect(LocalizedText.table[literal.text]?.count == 3, "\(literal.place): \(literal.text)")
        }
        let allowed = ["AppLanguage.swift", "MenuState.swift", "DurationAndPredecessorParser.swift", "SearchText.swift", "SpreadsheetIO.swift", "CountryList.swift"]
        // Geliştiricinin adı çevrilmez
        for literal in all where !literal.isTranslated && literal.text != "Harun Turanlı" && literal.text.contains(where: { "çğışöüÇĞİŞÖÜ".contains($0) }) {
            // Enum değerleri title ile çevrilir; ötekiler içe aktarmada tanınan yazımlardır
            let isRawValue = literal.line.trimmingCharacters(in: .whitespaces).hasPrefix("case ") && literal.line.contains(" = ")
            #expect(isRawValue || allowed.contains { literal.place.hasPrefix($0) }, "Çevrilmeyen metin, \(literal.place): \(literal.text)")
        }
    }

    @Test("Çeviriler kaynak metindeki bütün değerleri kullanır")
    func placeholders() {
        #expect(LocalizedText.table.count > 600)
        for (key, translations) in LocalizedText.table {
            let count = key.components(separatedBy: "{}").count - 1
            for (language, text) in translations {
                let used = Set(text.matches(of: /\{(\d)/).compactMap { Int($0.1) })
                #expect(used == Set(0..<count), "\(language): \(key)")
                #expect(!text.isEmpty && text.first?.isWhitespace == key.first?.isWhitespace, "\(language): \(key)")
            }
        }
    }

    @Test("Seçeneklerin adları her dilde çevrilir")
    func optionTitles() {
        let keys = RibbonTab.allCases.map(\.rawValue) + ActiveWorkspaceView.allCases.map(\.rawValue) + GanttZoomLevel.allCases.map(\.rawValue)
            + TaskFilterMode.allCases.map(\.rawValue) + AppAppearance.allCases.map(\.rawValue)
            + SpecialDayDraft.Kind.allCases.map(\.rawValue) + DashboardSummary.Status.allCases.map(\.rawValue)
        for key in keys { #expect(LocalizedText.table[key]?.count == 3, "\(key)") }
        #expect(translated(.german) { RibbonTab.task.title } == "Vorgang")
        #expect(translated(.french) { AppAppearance.dark.title } == "Sombre")
    }

    @Test("Tekil, çoğul ve metin içindeki süslü parantezler")
    func pluralsAndValues() {
        #expect(translated(.english) { L("\(1) görev kaydırıldı.") } == "1 task moved.")
        #expect(translated(.english) { L("\(0) görev kaydırıldı.") } == "0 tasks moved.")
        #expect(translated(.german) { L("\(2) görev kaydırıldı.") } == "2 Vorgänge verschoben.")
        #expect(translated(.french) { L("\(0) görev kaydırıldı.") } == "0 tâche décalée.")
        #expect(translated(.english) { RegionalFormat().movedDays(-480, perDay: 480) } == "−1 day")
        #expect(translated(.english) { RegionalFormat().movedDays(720, perDay: 480) } == "+1.5 days")
        #expect(translated(.english) { L("Bağı kaldır: \("{1}") → \("B")") } == "Remove link: {1} → B")
        #expect(L("Bağı kaldır: \("{1}") → \("B")") == "Bağı kaldır: {1} → B")
    }

    @Test("Hatalar seçilen dilde ve teknik ayrıntı olmadan anlatılır", arguments: AppLanguage.allCases)
    func errors(_ language: AppLanguage) {
        let database = DatabaseError(resultCode: .SQLITE_ERROR, message: "no such table: task", sql: "SELECT * FROM task")
        let wrapped = NSError(domain: "Test", code: 7, userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))])
        translated(language) {
            #expect(UserMessage.text(for: database) == L("Proje verileri okunamadı ya da yazılamadı."))
            #expect(UserMessage.text(for: wrapped) == L("Diskte yeterli boş alan yok."))
            #expect(UserMessage.text(for: URLError(.notConnectedToInternet)) == L("İnternet bağlantısı yok ya da kesildi."))
            #expect(UserMessage.text(for: CocoaError(.fileWriteNoPermission)) == L("Dosyaya ya da klasöre erişim izni yok. Başka bir yer seçin."))
            #expect(UserMessage.text(for: NSError(domain: "Test", code: 7)) == L("Beklenmeyen bir sorun oluştu. Yeniden deneyin."))
            let bridge = MPXJBridgeError.processFailed(exitCode: 1, stderr: "java.lang.NullPointerException")
            #expect(!UserMessage.text(for: bridge).contains("java"))
            #expect(UserMessage.text(for: UserError(database)) == L("Proje verileri okunamadı ya da yazılamadı."))
        }
    }

    @Test("Sistem hata metinleri ekranda gösterilmez")
    func noSystemErrorTexts() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for folder in ["Core", "Sources"] {
            let files = FileManager.default.enumerator(at: root.appending(path: folder), includingPropertiesForKeys: nil)
            for case let url as URL in try #require(files) where url.pathExtension == "swift" {
                let code = try String(contentsOf: url, encoding: .utf8)
                #expect(!code.contains(".localizedDescription") && !code.contains("presentError("), "\(url.lastPathComponent)")
            }
        }
    }

    // MARK: Biçimler

    @Test("Tarih, sayı, para ve yüzde dile göre yazılır ve geri okunur", arguments: AppLanguage.allCases)
    func formats(_ language: AppLanguage) {
        let expected: [AppLanguage: [String]] = [
            .turkish: ["05.01.2026", "05.01.26", "₺35.000", "%41", "1.500,5"],
            .english: ["05 Jan 2026", "05 Jan 26", "₺35,000", "41%", "1,500.5"],
            .german: ["05.01.2026", "05.01.26", "35.000\u{A0}₺", "41\u{A0}%", "1.500,5"],
            .french: ["05/01/2026", "05/01/26", "35\u{202F}000\u{A0}₺", "41\u{A0}%", "1\u{202F}500,5"]
        ]
        translated(language) {
            let written = [
                DateText.format(Fixture.monday), DateText.formatShort(Fixture.monday), CurrencyText.format(35_000, currencyCode: "TRY"),
                NumberText.percent(41), NumberText.format(1500.5)
            ]
            #expect(written == expected[language])
            for month in 0..<12 {
                let epoch = Fixture.monday - Fixture.monday % Fixture.day + Int64(month) * 30 * Fixture.day
                #expect(DateText.parse(DateText.format(epoch), defaultYear: 2000) == epoch)
            }
            for value in [0, 0.5, 12.25, 999, 1000, 1234, 1_234_567.89] { #expect(NumberText.parse(NumberText.format(value)) == value) }
            for minutes in [0, 30, 60, 240, 480, 720, 2400] {
                let text = DurationAndPredecessorParser.formatDuration(minutes)
                // Bir dilde yazılan süre, başka bir dilde de aynı okunur
                for reader in AppLanguage.allCases {
                    #expect(translated(reader) { DurationAndPredecessorParser.parseDurationMinutes(text) } == minutes, "\(text) \(reader)")
                }
            }
        }
    }

    @Test("Süre birimleri ve İngilizce ay adları her dilde anlaşılır")
    func units() {
        let days = ["2g", "2 gün", "2d", "2 days", "2T", "2 Tage", "2j", "2 jours"]
        for text in days { #expect(DurationAndPredecessorParser.parseDurationMinutes(text) == 960, "\(text)") }
        for text in ["1hf", "1w", "1 Woche", "1sem", "1 semaine"] { #expect(DurationAndPredecessorParser.parseDurationMinutes(text) == 2400, "\(text)") }
        for text in ["3s", "3h", "3 Std.", "3 Stunden", "3 heures"] { #expect(DurationAndPredecessorParser.parseDurationMinutes(text) == 180, "\(text)") }
        #expect(DurationAndPredecessorParser.parseDurationMinutes("3 elma") == nil)
        #expect(DurationAndPredecessorParser.parsePredecessorsStrictly("3SS+2T, 4FF-1j")?.map(\.lagMinutes) == [960, -480])
        #expect(DateText.parse("5 January 2026", defaultYear: 2000) == DateText.parse("5.1.2026", defaultYear: 2000))
        #expect(DateText.parse("5 Jan", defaultYear: 2026) == DateText.parse("5.1.2026", defaultYear: 2000))
        #expect(DateText.parse("31 Feb 2026", defaultYear: 2000) == nil)
        #expect(DateText.parse("5 elma 2026", defaultYear: 2000) == nil)
        #expect(NumberText.parse("1,500") == 1.5 && translated(.english) { NumberText.parse("1,500") } == 1500)
        #expect(NumberText.parse("1.500") == 1500 && translated(.english) { NumberText.parse("1.500") } == 1.5)
    }

    // MARK: Dosyalar

    @Test("Her dilde yazılan CSV her dilde aynı okunur", arguments: AppLanguage.allCases)
    func csvBetweenLanguages(_ writer: AppLanguage) throws {
        let project = Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c")
        let day = Fixture.monday - Fixture.monday % Fixture.day
        let first = TaskItem(
            projectId: project.id, wbsCode: "1", sortOrder: 0, name: "Bir; iki, üç", durationMinutes: 720, startDate: Fixture.monday,
            endDate: Fixture.monday, constraintType: .SNET, constraintDate: Fixture.monday, percentComplete: 12.5, fixedCost: 1500.5
        )
        let second = TaskItem(
            projectId: project.id, wbsCode: "2", sortOrder: 1, name: "Ä", schedulingMode: .manual, durationMinutes: 240,
            startDate: Fixture.monday, endDate: Fixture.monday
        )
        let third = TaskItem(projectId: project.id, wbsCode: "3", sortOrder: 2, name: "C", durationMinutes: 30, startDate: day, endDate: day)
        let links = [
            TaskDependency(projectId: project.id, predecessorId: first.id, successorId: third.id, type: .SS, lagMinutes: 960),
            TaskDependency(projectId: project.id, predecessorId: second.id, successorId: third.id, type: .FS, lagMinutes: 0)
        ]
        let text = try #require(SpreadsheetIO.decode(translated(writer) {
            SpreadsheetIO.exportCSV(project: project, tasks: [first, second, third], dependencies: links)
        }))
        for reader in AppLanguage.allCases {
            try translated(reader) {
                let mapping = try #require(SpreadsheetIO.detectMapping(inCSV: text))
                let result = SpreadsheetIO.importTasks(fromCSV: text, projectId: "x", projectStart: Fixture.monday, mapping: mapping)
                #expect(result.problems.isEmpty, "\(writer) → \(reader): \(result.problems)")
                #expect(result.tasks.map(\.name) == ["Bir; iki, üç", "Ä", "C"])
                #expect(result.tasks.map(\.durationMinutes) == [720, 240, 30])
                #expect(result.tasks.map(\.schedulingMode) == [.auto, .manual, .auto])
                #expect(result.tasks[0].constraintType == .SNET && result.tasks[0].constraintDate == Fixture.monday)
                #expect(result.tasks[0].percentComplete == 12.5 && result.tasks[0].fixedCost == 1500.5)
                #expect(result.dependencies.map(\.lagMinutes) == [960, 0] && result.dependencies.map(\.type) == [.SS, .FS])
            }
        }
    }

    @Test("Örnek proje, PDF, Dashboard, CSV ve XML seçilen dildedir; Türkçe metin kalmaz", arguments: others)
    func outputs(_ language: AppLanguage) async throws {
        try await AppLanguage.$override.withValue(language) {
            let vm = ProjectViewModel(document: ProjectDocument())
            await settle(vm)
            #expect(vm.project.name == L("Yeni Proje") && vm.project.name != "Yeni Proje")
            vm.loadSampleProject()
            await settle(vm)
            vm.captureBaseline0()
            await settle(vm)
            #expect(vm.project.name == SampleProject.name && vm.tasks.count == 46 && vm.dependencies.count == 44)

            let now = vm.project.startDate + 40 * Fixture.day
            let summary = try #require(vm.dashboardSummary(now: now))
            let letterhead = Letterhead(companyName: "ACME", customerName: "Globex", logo: nil)
            let plan = try PDFExportEngine.exportPDF(project: vm.project, tasks: vm.tasks, options: PDFExportOptions(), letterhead: letterhead)
            let page = try CustomerDashboardPage(vm: vm, summary: summary, letterhead: letterhead).data(.pdf)
            let planText = try #require(PDFDocument(data: plan)?.string)
            let pageText = try #require(PDFDocument(data: page)?.string)
            let csv = try #require(SpreadsheetIO.decode(SpreadsheetIO.exportCSV(project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies)))
            let xml = MSPDIXMLExporter.exportXML(
                project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies, resources: vm.resources, assignments: vm.assignments
            )
            for title in [L("Görev Adı"), L("Süre"), L("Müşteri")] { #expect(planText.contains(title), "\(title)") }
            for title in [L("Tamamlanma"), L("Kalan Süre"), L("Görev Durumu"), L("Kilometre Taşları"), L("Aşamalar")] {
                #expect(pageText.contains(title), "\(title)")
            }
            let screen = (vm.overloads.map(vm.describe) + vm.calendarExceptions.map(\.name)
                + summary.costShares.map(\.name) + [vm.plainText(of: vm.tasks)]).joined(separator: "\n")
            for (name, text) in [("PDF", planText), ("Dashboard", pageText), ("CSV", csv), ("XML", xml), ("Ekran", screen)] {
                let turkish = text.replacingOccurrences(of: "Atatürk", with: "").filter { "ğışĞİŞ".contains($0) }
                #expect(turkish.isEmpty, "\(name) içinde Türkçe harf: \(turkish)")
            }
        }
    }

    @Test("Tatiller dile göre adlandırılır ve dil değişince ikinci kez eklenmez")
    func holidays() async throws {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.loadTurkeyHolidays()
        await settle(vm)
        for language in AppLanguage.allCases {
            try translated(language) {
                #expect(try vm.missingHolidays(in: "TR").isEmpty)
                let names = try turkishHolidays(calendarId: "c").map(\.name)
                #expect(names.count == vm.calendarExceptions.count)
                if language != .turkish { #expect(!names.contains { $0.contains("Bayram") || $0.contains("Arife") || $0.contains("Günü") }) }
            }
        }
        #expect(try translated(.english) { try turkishHolidays(calendarId: "c") }.contains { $0.name == "Eid al-Fitr (Eve)" })
    }

    // MARK: Seçim

    @Test("Seçim yapılana kadar Türkçe, sonra seçilen dil kullanılır")
    func startLanguage() throws {
        let name = "LocalizationTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(AppLanguage.saved(in: defaults) == .turkish)
        defaults.set("fr", forKey: AppLanguage.storageKey)
        #expect(AppLanguage.saved(in: defaults) == .french)
    }
}
