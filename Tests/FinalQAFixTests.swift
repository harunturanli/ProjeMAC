import AppKit
import Carbon
import Combine
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

/// QA_FINAL_REPORT.md içindeki düzeltilen bulgular
@Suite("Son QA düzeltmeleri", .serialized)
@MainActor
struct FinalQAFixTests {
    // MARK: BUG-02

    @Test("Büyük projede toplu değişiklik görev başına yayın yapmaz")
    func bulkChanges() async throws {
        let vm = await makeViewModel()
        vm.tasks = (0..<400).map { TaskItem(projectId: vm.project.id, outlineLevel: $0 % 10 == 0 ? 0 : 1, name: "G\($0)", startDate: Fixture.monday, endDate: Fixture.monday) }
        vm.rebuildHierarchy()
        #expect(vm.tasks.filter { $0.taskType == .summary }.count == 40)

        var changes = 0
        let watch = vm.objectWillChange.sink { changes += 1 }
        defer { watch.cancel() }
        vm.tasks = vm.tasks.map { var task = $0; task.calculatedCost = 5; task.parentId = nil; return task }
        changes = 0
        vm.recomputeTaskCosts()
        vm.rebuildHierarchy()
        #expect(changes <= 4, "\(changes) yayın")
        #expect(vm.tasks.allSatisfy { $0.calculatedCost == 0 })
        #expect(vm.tasks[1].parentId == vm.tasks[0].id)

        changes = 0
        vm.recomputeTaskCosts()
        vm.rebuildHierarchy()
        #expect(changes == 0, "Değişen bir şey yokken \(changes) yayın")
    }

    @Test("Yalnızca değişen satırlar yazılır; dosya ekranla aynı kalır")
    func savesWhatChanged() async throws {
        let vm = await makeViewModel()
        vm.captureBaseline0()
        await settle(vm)
        let leaf = try #require(vm.tasks.first { $0.taskType == .task })
        vm.updateTaskName(id: leaf.id, name: "Yeni ad")
        await settle(vm)
        var file = try reopen(vm)
        #expect(file.tasks == vm.tasks)
        #expect(Set(file.dependencies.map(\.id)) == Set(vm.dependencies.map(\.id)))
        #expect(file.assignments.count == vm.assignments.count)

        vm.selectedTaskId = leaf.id
        vm.deleteSelectedTask()
        await settle(vm)
        vm.performUndo()
        await settle(vm)
        file = try reopen(vm)
        #expect(file.tasks == vm.tasks)
        #expect(file.dependencies.count == vm.dependencies.count)
        #expect(file.baselineTasks.count == vm.baselineTasks.count)
    }

    // MARK: BUG-04

    @Test("Hata nedeni macOS'in penceresine ulaşır")
    func reason() {
        let error = UserError(CocoaError(.fileReadCorruptFile)) as NSError
        #expect(error.localizedFailureReason == L("Dosya bozuk ya da bir ProjeMAC projesi değil."))
    }

    // MARK: BUG-05

    private func layout(_ id: String) throws -> TISInputSource {
        let filter = [kTISPropertyInputSourceID as String: "com.apple.keylayout.\(id)"] as CFDictionary
        let found = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return try #require(found?.first)
    }

    @Test("Yakınlaştırma tuşu ekran görüntüsü kısayoluyla çakışmaz")
    func zoomKey() throws {
        #expect(KeyboardLayout.typesPlusWithScreenshotKeys(try layout("Turkish-QWERTY-PC")))
        for id in ["US", "German", "French", "British"] {
            #expect(!KeyboardLayout.typesPlusWithScreenshotKeys(try layout(id)), "\(id)")
        }
    }

    // MARK: BUG-06

    @Test("macOS'in eklediği menü öğeleri de çevrilir", arguments: AppLanguage.allCases)
    func systemMenus(language: AppLanguage) {
        let main = NSMenu(), file = NSMenu(title: "Dosya"), recent = NSMenu(title: "Son Kullanılanı Aç")
        let top = NSMenuItem(title: "Dosya", action: nil, keyEquivalent: "")
        top.submenu = file
        main.addItem(top)
        func add(_ title: String, _ action: String, alternate: Bool = false) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: Selector(action), keyEquivalent: "s")
            item.keyEquivalentModifierMask = alternate ? [.command, .option] : .command
            item.isAlternate = alternate
            file.addItem(item)
            return item
        }
        let close = add("Kapat", "performClose:"), all = add("Tümünü Kapat", "closeAll:", alternate: true)
        let copy = add("Çoğalt", "duplicateDocument:"), saveAs = add("Farklı Kaydet…", "saveDocumentAs:", alternate: true)
        let open = NSMenuItem(title: "Son Kullanılanı Aç", action: nil, keyEquivalent: "")
        recent.addItem(withTitle: "Menüyü Temizle", action: #selector(NSDocumentController.clearRecentDocuments(_:)), keyEquivalent: "")
        open.submenu = recent
        file.addItem(open)

        let settings = NSMenuItem(title: "Réglages…", action: nil, keyEquivalent: ","), revert = NSMenuItem(title: "Revert To", action: nil, keyEquivalent: "")
        file.addItem(settings)
        file.addItem(revert)
        AppLanguage.$override.withValue(language) {
            SystemMenus.translate(main)
            #expect([settings, revert].map(\.title) == [L("Ayarlar…"), L("Geri Dön")])
            #expect([close, all, copy, saveAs, open].map(\.title)
                == [L("Kapat"), L("Tümünü Kapat"), L("Çoğalt"), L("Farklı Kaydet…"), L("Son Kullanılanı Aç")])
            #expect(recent.items.first?.title == L("Menüyü Temizle"))
        }
    }

    // MARK: BUG-11

    @Test("Ukrayna'da tatil yokluğu eksik veri sayılmaz")
    func countryWithoutDaysOff() throws {
        let catalog = try bundledHolidays()
        #expect(ProjectSettingsView.countries.contains("UA") && catalog.countries.contains("UA"))
        #expect(catalog.hasNoDaysOff(in: "UA") && catalog.holidays(in: "UA", years: catalog.years).isEmpty)
        #expect(catalog.countries.filter(catalog.hasNoDaysOff) == ["UA"])
        #expect(!catalog.hasNoDaysOff(in: "AQ"))
    }

    // MARK: SEC-13

    @Test("XML ve CSV okunurken pencere beklemez")
    func importsInBackground() async throws {
        let vm = await makeViewModel()
        let before = vm.tasks, lines = (1...5_000).map { "G\($0);1g;" }.joined(separator: "\n")
        try await importFile(Data("Ad;Süre;Öncüller\n\(lines)".utf8), ext: "csv", into: vm) {
            vm.importCSVDialog()
            #expect(vm.tasks == before && vm.toastMessage == L("Dosya okunuyor…"))
        }
        #expect(vm.tasks.count == before.count + 5_000)
        try await importFile(Data("<Project><Tasks/></Project>".utf8), ext: "xml", into: vm) {
            vm.importMSPDIXMLDialog()
            #expect(vm.toastMessage == L("Dosya okunuyor…"))
        }
        #expect(vm.tasks.count == before.count + 5_000)
    }

    // MARK: BUG-12

    @Test("PNG'de son güne denk gelen kilometre taşı sayfanın içinde kalır")
    func milestoneInsidePage() throws {
        let project = Project(name: "P", startDate: Fixture.monday, defaultCalendarId: "c")
        let end = Fixture.monday + 30 * Fixture.day
        let tasks = [
            TaskItem(projectId: project.id, name: "A", startDate: Fixture.monday, endDate: end),
            TaskItem(projectId: project.id, name: "Son", taskType: .milestone, durationMinutes: 0, startDate: end, endDate: end)
        ]
        let image = try #require(NSBitmapImageRep(data: PDFExportEngine.exportPNG(project: project, tasks: tasks)))
        var red: [Int] = []
        var ink: [Int] = []
        for x in (image.pixelsWide * 3 / 4)..<image.pixelsWide {
            for y in stride(from: 0, to: image.pixelsHigh, by: 2) {
                guard let c = image.colorAt(x: x, y: y) else { continue }
                if c.redComponent < 0.97 || c.blueComponent < 0.97 { ink.append(x) }
                if c.redComponent > 0.7, c.blueComponent < 0.5 { red.append(x) }
            }
        }
        #expect(!red.isEmpty)
        #expect(try #require(red.max()) < (try #require(ink.max())))
    }
}
