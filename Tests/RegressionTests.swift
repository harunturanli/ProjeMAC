import AppKit
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Regresyonlar — İçe/Dışa Aktarma, Görev İşlemleri ve Hesaplama", .serialized)
@MainActor
struct RegressionTests {

    // MARK: İçe / dışa aktarma

    @Test("XML gidiş-dönüşü kısıt tarihini ve manuel modu korur")
    func xmlKeepsConstraintDateAndMode() throws {
        let date = Fixture.monday + 14 * Fixture.day
        let xml = MSPDIXMLExporter.exportXML(
            project: Project(id: "x", name: "P", startDate: Fixture.monday, defaultCalendarId: "c"),
            tasks: [
                TaskItem(id: "A", projectId: "x", name: "A", startDate: Fixture.monday, endDate: Fixture.monday, constraintType: .SNET, constraintDate: date),
                TaskItem(id: "B", projectId: "x", name: "B", schedulingMode: .manual, startDate: date, endDate: date)
            ],
            dependencies: [], resources: [], assignments: []
        )
        let tasks = try MSPDIXMLImporter.importXML(data: Data(xml.utf8)).tasks
        try #require(tasks.count == 2)
        #expect(tasks[0].constraintType == .SNET)
        #expect(tasks[0].constraintDate == date)
        #expect(tasks[1].schedulingMode == .manual)
    }

    @Test("MSPDI içindeki Baseline ve TimephasedData görev alanlarını ezmez")
    func xmlNestedElementsDoNotOverwriteTask() throws {
        let xml = """
        <Project xmlns="http://schemas.microsoft.com/project"><StartDate>2026-01-05T09:00:00</StartDate><Tasks>
        <Task><UID>1</UID><Name>A</Name><OutlineLevel>1</OutlineLevel><Duration>PT40H0M0S</Duration>
          <Baseline><Number>0</Number><Duration>PT8H0M0S</Duration></Baseline>
          <TimephasedData><Type>11</Type><UID>99</UID><Value>0</Value></TimephasedData></Task>
        <Task><UID>2</UID><Name>B</Name><OutlineLevel>1</OutlineLevel><Duration>PT8H0M0S</Duration>
          <PredecessorLink><PredecessorUID>1</PredecessorUID><Type>1</Type></PredecessorLink></Task>
        </Tasks></Project>
        """
        let bundle = try MSPDIXMLImporter.importXML(data: Data(xml.utf8))
        try #require(bundle.tasks.count == 2)
        #expect(bundle.tasks[0].durationMinutes == 2400)
        #expect(bundle.dependencies.count == 1)
    }

    @Test("Uygulama kendi dışa aktardığı CSV'yi geri okuyabilir")
    func csvOwnRoundtrip() async throws {
        let vm = await makeViewModel()
        vm.updateTaskField(id: vm.tasks[1].id) { $0.fixedCost = 1250.5; $0.percentComplete = 40 }
        await settle(vm)
        let original = vm.tasks
        let csv = SpreadsheetIO.exportCSV(project: vm.project, tasks: vm.tasks, dependencies: vm.dependencies)
        try withTemporaryFile(csv, ext: "csv") { url in
            try withOpenPanelReturning(url) { vm.importCSVDialog() }
        }
        await settle(vm)
        #expect(vm.tasks.count == 8)
        #expect(vm.tasks.suffix(4).map(\.name) == original.map(\.name))
        #expect(vm.tasks.suffix(4).map(\.outlineLevel) == original.map(\.outlineLevel))
        #expect(vm.tasks.suffix(4).map(\.durationMinutes) == original.map(\.durationMinutes))
        #expect(vm.tasks.suffix(4).map(\.taskType) == original.map(\.taskType))
        #expect(vm.tasks[5].fixedCost == 1250.5)
        #expect(vm.tasks[5].percentComplete == 40)
        #expect(vm.dependencies.count == 4)
    }

    @Test(".mpp dönüştürücüsünün büyük çıktısı uygulamayı kilitlemez")
    func sidecarLargeOutputDoesNotDeadlock() async throws {
        let script = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).sh")
        try "#!/bin/sh\nhead -c 300000 /dev/zero | tr '\\0' ' '\n".write(to: script, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
        defer { try? FileManager.default.removeItem(at: script) }

        let finished = Flag()
        Thread.detachNewThread {
            _ = try? MPXJSidecarBridge(helperURL: script).importMPP(fileURL: script)
            finished.set()
        }
        for _ in 0..<40 where !finished.isSet { try await Task.sleep(for: .milliseconds(100)) }
        let completed = finished.isSet
        if !completed {
            // Takılan betiği kapat ki bekleyen iş parçacığı sonlansın.
            let kill = Process()
            kill.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
            kill.arguments = ["-f", script.lastPathComponent]
            try kill.run()
            kill.waitUntilExit()
        }
        #expect(completed)
    }

    // MARK: Görev işlemleri ve hesaplama

    @Test("Geçersiz öncül metni mevcut bağları silmez")
    func invalidPredecessorTextKeepsLinks() async {
        let vm = await makeViewModel()
        let id = vm.tasks[2].id
        #expect(vm.dependencies.contains { $0.successorId == id })
        vm.updatePredecessors(for: id, text: "abc")
        await settle(vm)
        #expect(vm.dependencies.contains { $0.successorId == id })
    }

    @Test("Özet göreve verilen bağımlılık uygulanır veya uyarı üretir")
    func summaryPredecessorIsNotIgnored() async throws {
        let vm = await makeViewModel()
        vm.selectedTaskId = nil
        vm.addTask()
        await settle(vm)
        let id = try #require(vm.tasks.last?.id)
        vm.updatePredecessors(for: id, text: "1")
        await settle(vm)
        let successor = try #require(vm.tasks.last)
        let applied = successor.startDate >= vm.tasks[0].endDate
        let rejected = !vm.dependencies.contains { $0.successorId == id }
        #expect(applied || rejected || !vm.violations.isEmpty)
    }

    @Test("Alt görevi olan görev girintilenince alt görevi de bir seviye iner")
    func indentMovesChildren() async throws {
        let vm = await makeViewModel()
        let pid = vm.project.id
        vm.tasks = [
            TaskItem(id: "P", projectId: pid, name: "P", startDate: Fixture.monday, endDate: Fixture.monday),
            TaskItem(id: "S", projectId: pid, name: "S", taskType: .summary, startDate: Fixture.monday, endDate: Fixture.monday),
            TaskItem(id: "C", projectId: pid, parentId: "S", outlineLevel: 1, name: "C", startDate: Fixture.monday, endDate: Fixture.monday)
        ]
        vm.dependencies = []
        vm.selectedTaskId = "S"
        vm.indentSelectedTask()
        await settle(vm)
        #expect(vm.tasks[1].outlineLevel == 1)
        #expect(vm.tasks[2].outlineLevel == 2)
    }

    @Test("Malzeme maliyeti birim × ücrettir, süreyle çarpılmaz")
    func materialCostIgnoresDuration() async throws {
        let vm = await makeViewModel()
        vm.addResource(name: "Beton", type: .material, standardRate: 100, costPerUse: 0, maxUnits: 1)
        let material = try #require(vm.resources.first { $0.name == "Beton" })
        vm.assignResource(resourceId: material.id, to: vm.tasks[1].id, units: 1)
        await settle(vm)
        #expect(vm.tasks[1].calculatedCost == 100)
    }

    @Test("ALAP görevi aynı günün sonunda biter")
    func alapFinishesAtEndOfDay() async {
        let result = await SchedulingEngine().schedule(
            project: Project(id: "p", name: "p", startDate: Fixture.monday, defaultCalendarId: "c"),
            tasks: [
                TaskItem(id: "A", projectId: "p", name: "A", startDate: Fixture.monday, endDate: Fixture.monday, constraintType: .ALAP),
                TaskItem(id: "B", projectId: "p", name: "B", startDate: Fixture.monday, endDate: Fixture.monday)
            ],
            dependencies: [TaskDependency(projectId: "p", predecessorId: "A", successorId: "B")],
            calendar: CalendarCalculator()
        )
        #expect(result.tasks[0].startDate == Fixture.monday)
        #expect(result.tasks[0].endDate == Fixture.monday + 9 * 3600)
    }

    @Test("Öncülü olmayan görevde imkânsız FNLT kısıtı uyarı üretir")
    func impossibleDeadlineWithoutPredecessorWarns() async {
        let result = await SchedulingEngine().schedule(
            project: Project(id: "p", name: "p", startDate: Fixture.monday, defaultCalendarId: "c"),
            tasks: [TaskItem(id: "A", projectId: "p", name: "A", durationMinutes: 2400, startDate: Fixture.monday, endDate: Fixture.monday,
                             constraintType: .FNLT, constraintDate: Fixture.monday + 3600)],
            dependencies: [],
            calendar: CalendarCalculator()
        )
        #expect(result.tasks[0].totalSlackMinutes < 0)
        #expect(!result.violations.isEmpty)
    }

    @Test("Türkiye tatillerini ikinci kez yüklemek kayıtları çoğaltmaz")
    func holidaysAreNotDuplicated() async {
        let vm = await makeViewModel()
        vm.loadTurkeyHolidays()
        await settle(vm)
        #expect(vm.calendarExceptions.count == 134)
        vm.loadTurkeyHolidays()
        await settle(vm)
        #expect(vm.calendarExceptions.count == 134)
    }

    @Test("Anlaşılmayan gecikme veya olmayan satır da mevcut bağları korur", arguments: ["2FS+3xyz", "99", "3", "2, abc"])
    func rejectedPredecessorInput(text: String) async {
        let vm = await makeViewModel()
        let before = vm.dependencies
        vm.updatePredecessors(for: vm.tasks[2].id, text: text)
        await settle(vm)
        #expect(vm.dependencies == before)
        #expect(!vm.undoManager.canUndo)
    }

    @Test("Öncül alanını boşaltmak bağları kaldırır")
    func emptyPredecessorTextRemovesLinks() async {
        let vm = await makeViewModel()
        let id = vm.tasks[2].id
        vm.updatePredecessors(for: id, text: "")
        await settle(vm)
        #expect(!vm.dependencies.contains { $0.successorId == id })
    }

    @Test("Değişmeyen süre ve öncül girişi geri alma adımı oluşturmaz")
    func unchangedEditsAreIgnored() async {
        let vm = await makeViewModel()
        vm.updateTaskDuration(id: vm.tasks[1].id, text: "2g")
        vm.updatePredecessors(for: vm.tasks[2].id, text: "2")
        vm.setPercentComplete(id: vm.tasks[1].id, percent: 0)
        await settle(vm)
        #expect(!vm.undoManager.canUndo)
    }

    @Test("Çıkıntılanan görevin ardındaki kardeşler onun altına geçer, görünüm ile hiyerarşi aynı kalır")
    func outdentKeepsHierarchyConsistent() async {
        let vm = await makeViewModel()
        vm.selectedTaskId = vm.tasks[1].id
        vm.outdentSelectedTask()
        await settle(vm)
        #expect(vm.tasks.map(\.wbsCode) == ["1", "2", "2.1", "2.2"])
        #expect(vm.tasks[2].parentId == vm.tasks[1].id)
        #expect(vm.tasks[1].taskType == .summary)
        #expect(vm.tasks[0].taskType == .task)
    }

    private func schedule(_ tasks: [TaskItem], _ deps: [TaskDependency]) async -> ScheduleResult {
        await SchedulingEngine().schedule(
            project: Project(id: "p", name: "p", startDate: Fixture.monday, defaultCalendarId: "c"),
            tasks: tasks, dependencies: deps, calendar: CalendarCalculator()
        )
    }

    private func task(_ id: String, parent: String? = nil, days: Int = 1, type: TaskType = .task,
                      constraint: ConstraintType = .ASAP, date: Int64? = nil) -> TaskItem {
        TaskItem(id: id, projectId: "p", parentId: parent, outlineLevel: parent == nil ? 0 : 1, name: id, taskType: type,
                 durationMinutes: days * 480, startDate: Fixture.monday, endDate: Fixture.monday,
                 constraintType: constraint, constraintDate: date)
    }

    private func link(_ from: String, _ to: String, _ type: DependencyType = .FS) -> TaskDependency {
        TaskDependency(projectId: "p", predecessorId: from, successorId: to, type: type)
    }

    @Test("Özet göreve bağlı görev, özetin en geç biten alt görevinden sonra başlar")
    func summaryLinkUsesLatestChild() async {
        let tasks = [task("S", type: .summary), task("A", parent: "S", days: 1), task("B", parent: "S", days: 3), task("N")]
        let result = await schedule(tasks, [link("S", "N")])
        #expect(result.violations.isEmpty)
        #expect(result.tasks[3].startDate == Fixture.monday + 3 * Fixture.day)
        #expect(result.tasks[2].isCritical)
        #expect(!result.tasks[1].isCritical)
    }

    @Test("Özet göreve giren bağ tüm alt görevleri öteler")
    func linkIntoSummaryMovesChildren() async {
        let tasks = [task("N", days: 2), task("S", type: .summary), task("A", parent: "S"), task("B", parent: "S")]
        let result = await schedule(tasks, [link("N", "S")])
        #expect(result.tasks[1].startDate == Fixture.monday + 2 * Fixture.day)
        #expect(result.tasks[2].startDate == Fixture.monday + 2 * Fixture.day)
    }

    @Test("Özet görev üzerinden oluşan döngü ve desteklenmeyen bağ uyarı üretir")
    func summaryLinkProblemsAreReported() async {
        let tasks = [task("S", type: .summary), task("A", parent: "S"), task("N")]
        let cycle = await schedule(tasks, [link("S", "N"), link("N", "A")])
        #expect(cycle.violations.contains { $0.kind == .circularDependency })
        let unsupported = await schedule(tasks, [link("S", "N", .SS)])
        #expect(unsupported.violations.map(\.kind) == [.unsupportedDependency])
        #expect(unsupported.violations.first?.resolutions.first?.actionType == "remove_dependency")
    }

    @Test("ALAP görevi, ardılının gerçek başlangıcını aşmaz")
    func alapDoesNotOverlapSuccessor() async {
        let tasks = [task("A", constraint: .ALAP), task("P", days: 2), task("B"), task("Uzun", days: 10)]
        let result = await schedule(tasks, [link("A", "B"), link("P", "B")])
        // B, P yüzünden Çarşamba başlar; A Salı gününe kayar ama B ile çakışmaz.
        #expect(result.tasks[2].startDate == Fixture.monday + 2 * Fixture.day)
        #expect(result.tasks[0].startDate == Fixture.monday + Fixture.day)
        #expect(result.tasks[0].endDate <= result.tasks[2].startDate)
    }

    @Test("Karşılanabilen son tarih ve öncülsüz MSO uyarı üretmez")
    func satisfiableConstraintsDoNotWarn() async {
        let friday = Fixture.monday + 4 * Fixture.day + 9 * 3600
        let result = await schedule([
            task("A", days: 2, constraint: .FNLT, date: friday),
            task("B", constraint: .MSO, date: Fixture.monday + Fixture.day)
        ], [])
        #expect(result.violations.isEmpty)
    }

    @Test("Süre değişince atamanın iş miktarı ve maliyeti güncellenir")
    func assignmentFollowsDuration() async throws {
        let vm = await makeViewModel()
        vm.assignResource(resourceId: vm.resources[0].id, to: vm.tasks[1].id)
        vm.updateTaskDuration(id: vm.tasks[1].id, text: "4g")
        await settle(vm)
        #expect(vm.tasks[1].calculatedCost == 32 * 1200)
        let saved = try #require(reopen(vm).assignments.first)
        #expect(saved.workMinutes == 4 * 480)
        #expect(saved.plannedCost == 32 * 1200)
    }

    @Test("Arama büyük/küçük harf ve Türkçe karakter farkını yok sayar")
    func turkishSearch() {
        #expect(SearchText.normalize("İnşaat").contains(SearchText.normalize("inşaat")))
        #expect(SearchText.normalize("ISITMA").contains(SearchText.normalize("ısıtma")))
        #expect(SearchText.normalize("Şantiye Çatı").contains(SearchText.normalize("santiye cati")))
        #expect(!SearchText.normalize("İnşaat").contains(SearchText.normalize("beton")))
    }

    @Test("PNG büyük projede tüm görevleri içerir")
    func pngIncludesAllTasks() throws {
        let tasks = (0..<400).map { TaskItem(projectId: "p", name: "G\($0)", startDate: Fixture.monday, endDate: Fixture.monday + Fixture.day) }
        let png = try PDFExportEngine.exportPNG(project: Project(name: "p", startDate: Fixture.monday, defaultCalendarId: "c"), tasks: tasks)
        let image = try #require(NSBitmapImageRep(data: png))
        #expect(image.pixelsHigh >= 400 * 22)
    }
}

private final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    var isSet: Bool { lock.withLock { value } }
    func set() { lock.withLock { value = true } }
}
