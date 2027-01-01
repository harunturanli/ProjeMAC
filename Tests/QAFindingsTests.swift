import AppKit
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

/// v1.2.0 uçtan uca testinde bulunan hatalar. Numaralar QA raporundakilerdir.
@Suite("QA bulguları — Hesap ve dosya")
struct QAFindingsCoreTests {
    private let calendar = CalendarCalculator()
    private let project = Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c")

    private func task(_ id: String, days: Int = 1, parent: String? = nil, level: Int = 0, type: TaskType = .task, percent: Double = 0) -> TaskItem {
        TaskItem(
            id: id, projectId: "p", parentId: parent, outlineLevel: level, name: id, taskType: type,
            durationMinutes: type == .milestone ? 0 : days * 480, startDate: Fixture.monday, endDate: Fixture.monday, percentComplete: percent
        )
    }
    private func link(_ p: String, _ s: String) -> TaskDependency { TaskDependency(projectId: "p", predecessorId: p, successorId: s, type: .FS) }
    private func schedule(_ tasks: [TaskItem], _ links: [TaskDependency]) async -> ScheduleResult {
        await SchedulingEngine().schedule(project: project, tasks: tasks, dependencies: links, calendar: calendar)
    }
    private func read(_ csv: String) throws -> (tasks: [TaskItem], dependencies: [TaskDependency], problems: [String]) {
        let mapping = try #require(SpreadsheetIO.detectMapping(inCSV: csv))
        return SpreadsheetIO.importTasks(fromCSV: csv, projectId: "p", projectStart: Fixture.monday, mapping: mapping)
    }

    @Test("K1: 5000 görevlik zincir çökmeden hesaplanır, sonundaki döngü de bulunur")
    func longChain() async {
        let tasks = (0..<5000).map { task("t\($0)") }
        var links = (1..<5000).map { link("t\($0 - 1)", "t\($0)") }
        let result = await schedule(tasks, links)
        #expect(result.violations.isEmpty && result.tasks[4999].startDate > result.tasks[4998].startDate)
        links.append(link("t4999", "t4998"))
        let cycles = ViolationResolver.detectCycles(tasks: tasks, dependencies: links)
        #expect(cycles.count == 1 && cycles.first.map { Set($0.taskIds) } == ["t4998", "t4999"])
    }

    @Test("Y2: Kilometre taşı, öncülünün bittiği anda; ardılı ertesi iş günü")
    func milestoneStaysOnFinishDay() async {
        let result = await schedule([task("A", days: 5), task("M", type: .milestone), task("B")], [link("A", "M"), link("M", "B")])
        #expect(result.tasks[1].startDate == result.tasks[0].endDate)
        #expect(DateText.format(result.tasks[1].startDate) == "09.01.2026" && DateText.format(result.tasks[2].startDate) == "12.01.2026")
        #expect(result.tasks.filter(\.isCritical).count == 3)
        let last = await schedule([task("A", days: 5), task("M", type: .milestone)], [link("A", "M")])
        #expect(last.projectFinishDate == last.tasks[0].endDate)
    }

    @Test("Y5: Aşırı büyük süre ve gecikme reddedilir")
    func hugeNumbers() {
        #expect(DurationAndPredecessorParser.parseDurationMinutes("99999999999999999999g") == nil)
        #expect(DurationAndPredecessorParser.parsePredecessorsStrictly("1FS+99999999999999999999g") == nil)
        #expect(DurationAndPredecessorParser.parseDurationMinutes("3650g") == 3650 * 480)
    }

    @Test("O2: Yazıyla birimler anlaşılır", arguments: [("2 hafta", 4800), ("5 saat", 300), ("90 dakika", 90), ("3 gün", 1440)])
    func writtenUnits(text: String, minutes: Int) {
        #expect(DurationAndPredecessorParser.parseDurationMinutes(text) == minutes)
    }

    @Test("O4: Özet yüzdesi, iç içe aşamalarda da alt görevlerin süresine göre")
    func nestedPercent() throws {
        // İçteki özetin altında aynı anda yapılan iki görev: süresi 2 gün, işi 4 gün
        let tasks = [
            task("S", type: .summary), task("I", parent: "S", level: 1, type: .summary),
            task("a", days: 2, parent: "I", level: 2, percent: 100), task("b", days: 2, parent: "I", level: 2, percent: 100),
            task("c", days: 2, parent: "S", level: 1)
        ].map { var t = $0; t.endDate = calendar.addWorkingMinutes(t.durationMinutes, to: t.startDate); return t }
        let result = SummaryRollupEngine.rollup(tasks: tasks, calendar: calendar)
        let dashboard = try #require(DashboardSummary(
            project: project, tasks: result, resources: [], assignments: [], baselineTasks: [], calendar: calendar, now: Fixture.monday
        ))
        #expect(result[0].percentComplete == 67 && dashboard.percent.rounded() == 67)
    }

    @Test("O4: Açık iş varken özet %100 görünmez")
    func almostFinished() {
        let result = SummaryRollupEngine.rollup(
            tasks: [task("S", type: .summary), task("a", days: 999, parent: "S", level: 1, percent: 100), task("b", parent: "S", level: 1)], calendar: calendar
        )
        #expect(result[0].percentComplete == 99)
    }

    @Test("O9: Öncülünden önce başlayan manuel görev uyarılır, tarihi değişmez")
    func manualBeforePredecessor() async {
        var manual = task("B"); manual.schedulingMode = .manual
        let result = await schedule([task("A", days: 5), manual], [link("A", "B")])
        #expect(result.tasks[1].startDate == Fixture.monday)
        #expect(result.violations.first?.taskIds == ["B"] && result.violations.first?.resolutions.first?.actionType == "schedule_automatically")
        manual.startDate = Fixture.monday + 7 * Fixture.day
        #expect(await schedule([task("A", days: 5), manual], [link("A", "B")]).violations.isEmpty)
    }

    @Test("D11: 10 yılı aşan görevin bitişi süresiyle tutarlı")
    func veryLongTask() async {
        let result = await schedule([task("A", days: 4000)], [])
        #expect(calendar.workingMinutesBetween(start: result.tasks[0].startDate, end: result.tasks[0].endDate) == 4000 * 480)
    }

    @Test("Alt görevi olmayan özet, proje başlangıcını izler")
    func emptySummaryFollowsStart() async {
        var summary = task("S", type: .summary); summary.startDate -= 30 * Fixture.day
        #expect(await schedule([summary, task("A")], []).tasks[0].startDate == Fixture.monday)
    }

    @Test("Y6: CSV'de kullanılamayan her hücre bildirilir")
    func csvProblems() throws {
        let result = try read("Görev Adı;Süre;Öncüller;% Tamamlanma\nA;1 ay;;\nB;2g;99;elli\nC;;1x;50,5\nD;2 hafta;1;")
        #expect(result.problems.count == 4)
        #expect(result.problems[0].contains("A") && result.problems[0].contains("1 ay"))
        #expect(result.tasks.map(\.durationMinutes) == [480, 960, 480, 4800] && result.tasks[2].percentComplete == 50.5)
    }

    @Test("O8: Windows-1254 ve UTF-16 CSV okunur")
    func csvEncodings() throws {
        let text = "Görev Adı;Süre\nİş güvenliği şartı;2g"
        for encoding in [String.Encoding.utf8, .windowsCP1254, .utf16] {
            let data = try #require(text.data(using: encoding))
            let result = try read(try #require(SpreadsheetIO.decode(data)))
            #expect(result.tasks.first?.name == "İş güvenliği şartı")
        }
    }

    @Test("D9: Hücredeki tek tırnak sonraki satırları yutmaz")
    func csvLooseQuotes() {
        #expect(SpreadsheetIO.parseCSV("a;b\n5\" boru;1g\nKablo;2g").count == 3)
        #expect(SpreadsheetIO.parseCSV("a;b\n\"yarım;1g\nKablo;2g") == [["a", "b"], ["\"yarım", "1g"], ["Kablo", "2g"]])
        #expect(SpreadsheetIO.parseCSV("a;b\n\"5\"\" boru; uzun\";1g") == [["a", "b"], ["5\" boru; uzun", "1g"]])
    }

    @Test("D10: CSV kısıtları ve manuel planlamayı taşır; müşteri dosyasında yer almazlar")
    func csvConstraints() throws {
        var limited = task("A"); limited.constraintType = .FNLT; limited.constraintDate = Fixture.monday + 9 * 3600
        var manual = task("B"); manual.schedulingMode = .manual; manual.startDate += 3 * Fixture.day
        let csv = String(decoding: SpreadsheetIO.exportCSV(project: project, tasks: [limited, manual], dependencies: []), as: UTF8.self)
        let result = try read(csv)
        #expect(result.problems.isEmpty)
        #expect(result.tasks[0].constraintType == .FNLT && result.tasks[0].constraintDate == limited.constraintDate)
        #expect(result.tasks[1].schedulingMode == .manual && DateText.isSameDay(result.tasks[1].startDate, manual.startDate))
        let customer = try CustomerExport.data(.csv, project: project, tasks: [limited, manual], dependencies: [], calendar: nil, calendarExceptions: [])
        #expect(!String(decoding: customer, as: UTF8.self).contains("FNLT") && !String(decoding: customer, as: UTF8.self).contains("Kısıt"))
    }

    @Test("O5: Project dosyası olmayan ya da bozuk XML reddedilir")
    func foreignXML() {
        #expect(throws: (any Error).self) { try MSPDIXMLImporter.importXML(data: Data("<html><body/></html>".utf8)) }
        #expect(throws: (any Error).self) { try MSPDIXMLImporter.importXML(data: Data("<Project><Tasks>".utf8)) }
    }

    @Test("D8, O11: Kontrol karakterli ve adsız görevler XML'den geri okunur")
    func xmlNames() throws {
        var odd = task("A"); odd.name = "Ka\u{0B}blo"
        var nameless = task("B"); nameless.name = ""
        let xml = MSPDIXMLExporter.exportXML(project: project, tasks: [odd, nameless], dependencies: [], resources: [], assignments: [])
        #expect(try MSPDIXMLImporter.importXML(data: Data(xml.utf8)).tasks.map(\.name) == ["Kablo", "Adsız görev"])
    }
}

@Suite("QA bulguları — Proje", .serialized)
@MainActor
struct QAFindingsProjectTests {
    /// Boş projeye bir hafta arayla değil, hepsi proje başında `count` görev.
    private func project(_ count: Int) async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        vm.updateProjectSettings(name: "QA", startDate: Fixture.monday, currencyCode: "TRY")
        for _ in 0..<count { vm.addTask() }
        await settle(vm)
        vm.undoManager.clear()
        return vm
    }

    @Test("Y4: Kuruşlu sabit maliyet olduğu gibi kalır; hatalı tutar söylenir")
    func fixedCost() async {
        let vm = await project(1)
        vm.updateFixedCost(id: vm.tasks[0].id, text: "250.000,75")
        #expect(vm.tasks[0].fixedCost == 250_000.75 && NumberText.parse(NumberText.format(vm.tasks[0].fixedCost)) == 250_000.75)
        vm.updateFixedCost(id: vm.tasks[0].id, text: "abc")
        #expect(vm.tasks[0].fixedCost == 250_000.75 && vm.toastMessage?.contains("abc") == true)
    }

    @Test("Y5: Aşırı atama miktarı çökertmez")
    func hugeUnits() async {
        let vm = await project(1)
        vm.addResource(name: "Ekip", type: .work, standardRate: 1, costPerUse: 0, maxUnits: 1)
        vm.assignResource(resourceId: vm.resources[0].id, to: vm.tasks[0].id, units: 1e30)
        await settle(vm)
        #expect(vm.assignments.count == 1)
    }

    @Test("O2, O11: Hatalı süre, yüzde ve boş ad mesajla reddedilir", arguments: ["abc", "", "-5g", "99999999999999999999g"])
    func rejectedInput(text: String) async {
        let vm = await project(1)
        let before = vm.tasks
        vm.updateTaskDuration(id: before[0].id, text: text)
        #expect(vm.toastMessage?.contains("Süre") == true)
        vm.updatePercent(id: before[0].id, text: "elli")
        #expect(vm.toastMessage?.contains("Yüzde") == true)
        vm.updateTaskName(id: before[0].id, name: "  ")
        #expect(vm.toastMessage?.contains("boş") == true)
        #expect(vm.tasks == before && !vm.undoManager.canUndo)
        vm.updatePercent(id: before[0].id, text: "50,5")
        #expect(vm.tasks[0].percentComplete == 50.5)
    }

    @Test("O3: Son alt görevi silinen özet yeniden normal görev olur")
    func summaryWithoutSubtasks() async {
        let vm = await project(2)
        vm.updateTaskDuration(id: vm.tasks[0].id, text: "2g")
        vm.updateTaskDuration(id: vm.tasks[1].id, text: "5g")
        vm.selectedTaskId = vm.tasks[1].id
        vm.indentSelectedTask()
        await settle(vm)
        #expect(vm.tasks[0].taskType == .summary && vm.tasks[0].durationMinutes == 5 * 480)
        vm.deleteSelectedTask()
        await settle(vm)
        #expect(vm.tasks.count == 1 && vm.tasks[0].taskType == .task && vm.tasks[0].durationMinutes == 2 * 480)
    }

    @Test("D5: Girintile ve Çıkıntıla üstteki görevin süresini ve ilerlemesini korur")
    func indentAndBack() async {
        let vm = await project(2)
        vm.updateTaskDuration(id: vm.tasks[0].id, text: "2g")
        vm.updatePercent(id: vm.tasks[0].id, text: "50")
        vm.updateTaskDuration(id: vm.tasks[1].id, text: "5g")
        vm.selectedTaskId = vm.tasks[1].id
        vm.indentSelectedTask()
        await settle(vm)
        vm.outdentSelectedTask()
        await settle(vm)
        #expect(vm.tasks[0].taskType == .task && vm.tasks[0].durationMinutes == 960 && vm.tasks[0].percentComplete == 50)
    }

    @Test("O5: Görevsiz ya da yabancı XML projeyi boşaltmaz")
    func emptyImport() async throws {
        let vm = await project(2)
        for text in ["<html/>", "<Project><Tasks/></Project>"] {
            vm.toastMessage = nil
            try withTemporaryFile(Data(text.utf8), ext: "xml") { url in try withOpenPanelReturning(url) { vm.importMSPDIXMLDialog() } }
            #expect(vm.tasks.count == 2 && vm.toastMessage != nil && !vm.undoManager.canUndo)
        }
    }

    @Test("O6: Baseline kaydetme, üzerine yazma ve silme geri alınır; dosyaya da yansır")
    func baselineUndo() async throws {
        let vm = await project(2)
        vm.captureBaseline0()
        let first = vm.baselineTasks
        vm.updateTaskDuration(id: vm.tasks[0].id, text: "9g")
        await settle(vm)
        vm.captureBaseline0()
        #expect(vm.baselineTasks != first)
        vm.performUndo()
        await settle(vm)
        #expect(vm.baselineTasks == first)
        vm.clearBaseline0()
        #expect(try reopen(vm).baselineTasks.isEmpty)
        vm.performUndo()
        await settle(vm)
        #expect(vm.baselineTasks == first)
        #expect(try reopen(vm).baselineTasks.count == 2)
        vm.performRedo()
        await settle(vm)
        #expect(vm.baselineTasks.isEmpty)
        #expect(try reopen(vm).baselineTasks.isEmpty)
    }

    @Test("O6: Başka proje içe aktarılınca eski baseline kalmaz")
    func baselineAfterImport() async throws {
        let vm = await project(1)
        vm.captureBaseline0()
        let xml = MSPDIXMLExporter.exportXML(project: vm.project, tasks: vm.tasks, dependencies: [], resources: [], assignments: [])
        try withTemporaryFile(Data(xml.utf8), ext: "xml") { url in try withOpenPanelReturning(url) { vm.importMSPDIXMLDialog() } }
        await settle(vm)
        #expect(vm.baselineTasks.isEmpty)
        #expect(try reopen(vm).baselineTasks.isEmpty)
    }

    @Test("O12: Sürükleme kısıtı değiştirirse söyler; yerinden oynamayan görevde iz bırakmaz")
    func dragConstraint() async {
        let vm = await project(2)
        let id = vm.tasks[1].id
        vm.updateTaskField(id: id) { $0.constraintType = .FNLT; $0.constraintDate = Fixture.monday + 20 * Fixture.day }
        await settle(vm)
        vm.moveTaskStartDate(id: id, newStartEpoch: Fixture.monday + 2 * Fixture.day)
        #expect(vm.tasks[1].constraintType == .SNET && vm.toastMessage?.contains("En geç bitiş") == true)
        vm.updatePredecessors(for: id, text: "1")
        vm.updateTaskField(id: id) { $0.constraintType = .ASAP; $0.constraintDate = nil }
        await settle(vm)
        vm.undoManager.clear()
        vm.toastMessage = nil
        vm.moveTaskStartDate(id: id, newStartEpoch: Fixture.monday - 7 * Fixture.day)
        #expect(vm.tasks[1].constraintType == .ASAP && vm.toastMessage?.contains("taşınamıyor") == true && !vm.undoManager.canUndo)
    }

    @Test("D1: Gün sonundaki kilometre taşı bir gün taşınınca bir gün ilerler")
    func moveMilestone() async {
        let vm = await project(1)
        vm.addTask(type: .milestone)
        vm.updatePredecessors(for: vm.tasks[1].id, text: "1")
        await settle(vm)
        #expect(DateText.format(vm.tasks[1].startDate) == "05.01.2026")
        vm.moveTaskStartDate(id: vm.tasks[1].id, newStartEpoch: vm.tasks[1].startDate + Fixture.day)
        await settle(vm)
        #expect(DateText.format(vm.tasks[1].startDate) == "06.01.2026")
    }

    @Test("D4: Kaynak sırası dosyada korunur, silme geri alınınca da")
    func resourceOrder() async throws {
        let vm = await project(1)
        for name in ["Zeynep", "İnşaat", "Ali"] { vm.addResource(name: name, type: .work, standardRate: 1, costPerUse: 0, maxUnits: 1) }
        vm.assignResource(resourceId: vm.resources[0].id, to: vm.tasks[0].id)
        await settle(vm)
        func stored() throws -> [String] { try ResourceRepository(db: vm.document.database).fetchResources(projectId: vm.project.id).map(\.name) }
        #expect(try stored() == ["Zeynep", "İnşaat", "Ali"])
        vm.deleteResource(id: vm.resources[0].id)
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        #expect(try stored() == ["Zeynep", "İnşaat", "Ali"])
        #expect(try reopen(vm).assignments.count == 1)
    }

    @Test("D6: Süzgeç açıkken eklenen görev görünür")
    func addWhileFiltered() async {
        let vm = await project(1)
        vm.filterMode = .milestones
        vm.addTask()
        #expect(vm.visibleTasks.contains { $0.id == vm.selectedTaskId })
        vm.filterMode = .milestones
        vm.addTask(type: .milestone)
        #expect(vm.filterMode == .milestones)
    }

    @Test("D7: Bir şey değiştirmeyen düzenleme geri alma adımı oluşturmaz")
    func noEmptyUndoSteps() async {
        let vm = await project(1)
        let t = vm.tasks[0]
        vm.updateTaskField(id: t.id) { $0.fixedCost = t.fixedCost }
        vm.updateTaskDurationMinutes(id: t.id, minutes: t.durationMinutes)
        vm.moveTaskStartDate(id: t.id, newStartEpoch: t.startDate)
        #expect(!vm.undoManager.canUndo)
    }

    @Test("D12: Aynı adla eklenen kaynakta uyarı")
    func duplicateResource() async {
        let vm = await project(0)
        vm.addResource(name: "İnşaat Ekibi", type: .work, standardRate: 1, costPerUse: 0, maxUnits: 1)
        #expect(vm.toastMessage?.contains("zaten") != true)
        vm.addResource(name: "inşaat ekibi", type: .work, standardRate: 1, costPerUse: 0, maxUnits: 1)
        #expect(vm.toastMessage?.contains("zaten") == true)
    }

    @Test("K2: Kaydetme, bekleyen yazıyı hesaplanmış olarak dosyaya yazar")
    func saveNowIncludesPendingText() async throws {
        let vm = await project(1)
        let id = vm.tasks[0].id
        vm.pendingText.commit = { vm.updateTaskDuration(id: id, text: "5g") }
        vm.pendingText.finish()
        vm.saveNow()
        let saved = try reopen(vm).tasks[0]
        #expect(saved.durationMinutes == 2400 && DateText.format(saved.endDate) == "09.01.2026")
        #expect(vm.pendingText.commit == nil)
    }
}
