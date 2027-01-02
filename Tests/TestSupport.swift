import AppKit
import Foundation
import ObjectiveC
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

enum Fixture {
    /// 2026-01-05 09:00 UTC (Pazartesi)
    static let monday: Int64 = 1_767_603_600
    static let day: Int64 = 86_400
}

/// Dosya kaydedilip yeniden açıldığında okunacak içerik.
struct ReopenedProject {
    let tasks: [TaskItem]
    let dependencies: [TaskDependency]
    let assignments: [ResourceAssignment]
    let baselineTasks: [BaselineTask]
}

@MainActor
func makeViewModel() async -> ProjectViewModel {
    let vm = ProjectViewModel(document: sampleDocument())
    await settle(vm)
    return vm
}

/// ViewModel işlemleri kendi Task'larını başlatır; bitmelerini bekleyip son durumu yazar.
@MainActor
func settle(_ vm: ProjectViewModel) async {
    try? await Task.sleep(for: .milliseconds(150))
    await vm.rescheduleAndPersist()
}

@MainActor
func reopen(_ vm: ProjectViewModel) throws -> ReopenedProject {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).mproj")
    defer { try? FileManager.default.removeItem(at: url) }
    try vm.document.database.exportSnapshot(to: url)
    let db = try DatabaseManager(fileURL: url)
    let id = vm.project.id
    let baselines = BaselineRepository(db: db)
    return ReopenedProject(
        tasks: try TaskRepository(db: db).fetchTasks(projectId: id),
        dependencies: try TaskRepository(db: db).fetchDependencies(projectId: id),
        assignments: try ResourceRepository(db: db).fetchAllAssignments(projectId: id),
        baselineTasks: try baselines.fetchBaselines(projectId: id).flatMap { try baselines.fetchBaselineTasks(baselineId: $0.id) }
    )
}

/// Dosya seçme penceresini açmadan, `url` seçilmiş gibi `body`'yi çalıştırır.
@MainActor
func withOpenPanelReturning(_ url: URL, _ body: () -> Void) throws {
    try withPanel(NSOpenPanel.self, returning: url, body)
}

/// Kaydetme penceresini açmadan, `url` seçilmiş gibi `body`'yi çalıştırır.
@MainActor
func withSavePanelReturning(_ url: URL, _ body: () -> Void) throws {
    try withPanel(NSSavePanel.self, returning: url, body)
}

@MainActor
private func withPanel(_ panel: NSSavePanel.Type, returning url: URL, _ body: () -> Void) throws {
    let runModal = try #require(class_getInstanceMethod(panel, #selector(NSSavePanel.runModal)))
    let getURL = try #require(class_getInstanceMethod(panel, #selector(getter: NSSavePanel.url)))
    let runBlock: @convention(block) (AnyObject) -> Int = { _ in NSApplication.ModalResponse.OK.rawValue }
    let urlBlock: @convention(block) (AnyObject) -> NSURL = { _ in url as NSURL }
    let oldRun = method_setImplementation(runModal, imp_implementationWithBlock(runBlock))
    let oldURL = method_setImplementation(getURL, imp_implementationWithBlock(urlBlock))
    defer {
        method_setImplementation(runModal, oldRun)
        method_setImplementation(getURL, oldURL)
    }
    body()
}

func withTemporaryFile(_ data: Data, ext: String, _ body: (URL) throws -> Void) throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).\(ext)")
    defer { try? FileManager.default.removeItem(at: url) }
    try data.write(to: url)
    try body(url)
}

/// Chooses a file with this content in an import command and waits until it has been read.
@MainActor
func importFile(_ data: Data, ext: String, into vm: ProjectViewModel, _ command: () -> Void) async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString).\(ext)")
    defer { try? FileManager.default.removeItem(at: url) }
    try data.write(to: url)
    try withOpenPanelReturning(url, command)
    for _ in 0..<1_000 where vm.toastMessage == L("Dosya okunuyor…") { try await Task.sleep(for: .milliseconds(10)) }
    try #require(vm.toastMessage != L("Dosya okunuyor…"))
}

func sampleDocument() -> ProjectDocument {
    ProjectDocument(creating: { try ProjectTemplateFactory.seedStarterProject(in: $0) })
}

/// The holiday data as it is in the repository
func bundledHolidays() throws -> HolidayCatalog {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources/ProjeMAC/Resources/Holidays.json")
    return try HolidayCatalog(data: Data(contentsOf: url))
}

/// All confirmed Turkish holidays of the data, as entries for an empty calendar
func turkishHolidays(calendarId: String) throws -> [CalendarException] {
    let catalog = try bundledHolidays()
    return HolidayCatalog.missing(catalog.holidays(in: "TR", years: catalog.years), in: [], calendarId: calendarId)
}

extension ProjectViewModel {
    func loadTurkeyHolidays() {
        guard let week = activeCalendar?.workingWeek, let missing = try? missingHolidays(in: "TR"), !missing.isEmpty else { return }
        updateCalendar(week: week, exceptions: calendarExceptions + missing)
    }
}
