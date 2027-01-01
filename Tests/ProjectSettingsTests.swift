import AppKit
import Foundation
import SwiftUI
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Proje Ayarları", .serialized)
@MainActor
struct ProjectSettingsTests {
    private func stored(_ vm: ProjectViewModel) throws -> Project {
        try #require(try TaskRepository(db: vm.document.database).fetchProject(id: vm.project.id))
    }

    @Test("Ad, başlangıç ve para birimi dosyaya yazılır, görevler yeni tarihe kayar")
    func changesArePersisted() async throws {
        let vm = await makeViewModel()
        let duration = vm.tasks[1].durationMinutes
        vm.updateProjectSettings(name: "  Köprü İnşaatı ", startDate: Fixture.monday, currencyCode: "EUR")
        await settle(vm)
        let project = try stored(vm)
        #expect(project.name == "Köprü İnşaatı")
        #expect(project.startDate == Fixture.monday)
        #expect(project.currencyCode == "EUR")
        #expect(vm.tasks[1].startDate == Fixture.monday)
        #expect(vm.tasks[1].durationMinutes == duration)
        #expect(try reopen(vm).tasks[1].startDate == Fixture.monday)
    }

    @Test("Tek geri alma üç alanı ve görev tarihlerini geri getirir, yinele tekrar uygular")
    func undoAndRedo() async throws {
        let vm = await makeViewModel()
        let before = vm.project
        let dates = vm.tasks.map(\.startDate)
        vm.updateProjectSettings(name: "Yeni", startDate: Fixture.monday, currencyCode: "USD")
        await settle(vm)
        #expect(vm.tasks.map(\.startDate) != dates)
        vm.performUndo()
        await settle(vm)
        #expect(!vm.undoManager.canUndo)
        #expect(try stored(vm).name == before.name)
        #expect(vm.project.startDate == before.startDate)
        #expect(vm.project.currencyCode == before.currencyCode)
        #expect(vm.tasks.map(\.startDate) == dates)
        vm.performRedo()
        await settle(vm)
        #expect(vm.project.name == "Yeni")
        #expect(vm.tasks[1].startDate == Fixture.monday)
    }

    @Test("Değişiklik belgeyi düzenlendi olarak bildirir; değişiklik yoksa geri alma adımı oluşmaz")
    func reportsOnlyRealChanges() async {
        let vm = await makeViewModel()
        var changes = 0
        vm.onUserChange = { changes += 1 }
        vm.updateProjectSettings(name: vm.project.name, startDate: vm.project.startDate, currencyCode: vm.project.currencyCode)
        vm.updateProjectSettings(name: "   ", startDate: vm.project.startDate, currencyCode: vm.project.currencyCode)
        await settle(vm)
        #expect(changes == 0)
        #expect(!vm.undoManager.canUndo)
        vm.updateProjectSettings(name: "Yeni", startDate: vm.project.startDate, currencyCode: vm.project.currencyCode)
        await settle(vm)
        #expect(changes == 1)
    }

    @Test("Manuel görev yerinde kalır, hafta sonu başlangıcı ilk iş gününe kayar")
    func manualTasksAndWeekend() async {
        let vm = await makeViewModel()
        vm.toggleSchedulingMode(id: vm.tasks[1].id)
        await settle(vm)
        let manualStart = vm.tasks[1].startDate
        vm.unlink(row: 2)
        vm.updateProjectSettings(name: vm.project.name, startDate: Fixture.monday - 2 * Fixture.day, currencyCode: "TRY")
        await settle(vm)
        #expect(vm.tasks[1].startDate == manualStart)
        #expect(vm.tasks[2].startDate == Fixture.monday)
    }
}

private extension ProjectViewModel {
    func unlink(row: Int) { updatePredecessors(for: tasks[row].id, text: "") }
}
