import CryptoKit
import Foundation
import GRDB
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Tam Yedek ve Geri Yükleme")
@MainActor
struct BackupTests {
    private let settings = BackupSettings(language: "de", appearance: "Karanlık", checksForUpdates: false, companyName: "Işık A.Ş.")

    private func project(_ name: String) async throws -> (vm: ProjectViewModel, data: Data) {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        vm.loadSmallProject()
        vm.project.name = name
        vm.logos = ProjectLogos(company: Data([1, 2, 3]), customer: Data([4, 5]))
        await settle(vm)
        return (vm, try vm.document.snapshot())
    }

    private func make(_ sources: [BackupSource], password: String? = nil) throws -> Data {
        try BackupArchive.make(sources, settings: settings, appVersion: "1.3.0", appBuild: "11", password: password).data
    }

    private func withFolder(_ body: (URL) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try await body(folder)
    }

    /// İçerik değiştirilip sağlama toplamı yeniden yazılmış dosya
    private func resealed(_ data: Data) -> Data {
        let body = Data(data.dropLast(32))
        return body + Data(SHA256.hash(data: body))
    }

    @Test("Yedek bütün kayıtları, logoları ve ayarları aynen geri verir", arguments: [nil, "doğru parola"])
    func roundTrip(password: String?) async throws {
        let (vm, data) = try await project("Köprü")
        let backup = try make([.project(name: "Köprü", folder: "~/Documents", content: .data(data))], password: password)
        #expect(try BackupArchive.isEncrypted(backup) == (password != nil))
        if password != nil { #expect(backup.range(of: Data("Köprü".utf8)) == nil && backup.range(of: Data("Işık".utf8)) == nil) }
        let contents = try BackupArchive.read(backup, password: password)
        #expect(contents.manifest.settings == settings && contents.manifest.schemaVersion == DatabaseManager.schemaVersion)
        #expect(contents.projects.map(\.entry.name) == ["Köprü.mproj"] && contents.projects[0].entry.taskCount == vm.tasks.count)
        try await withFolder { folder in
            let result = try await BackupRestore.restore(contents, to: folder) {}
            #expect(result.written.map(\.lastPathComponent) == ["Köprü.mproj"])
            #expect(try Data(contentsOf: result.written[0]) == data)
            let db = try DatabaseManager(fileURL: result.written[0])
            #expect(try TaskRepository(db: db).fetchTasks(projectId: vm.project.id) == vm.tasks)
            #expect(try ProjectStateRepository(db: db).fetchLogos(projectId: vm.project.id) == vm.logos)
        }
    }

    @Test("Yedek her anda yazılır ve denetimden geçer; eskisinin yerini alır", arguments: [0, 0.37, 0.999], [nil, "doğru parola"])
    func written(fraction: Double, password: String?) async throws {
        let (_, data) = try await project("A")
        let output = try BackupArchive.make(
            [.project(name: "A", folder: nil, content: .data(data))], settings: settings, appVersion: "1.3.0", appBuild: "11",
            password: password, date: Date(timeIntervalSince1970: 1_800_000_000 + fraction)
        )
        try await withFolder { folder in
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("Yedek.projemacbackup")
            try Data("eski".utf8).write(to: url)
            try BackupArchive.write(output, to: url, password: password)
            #expect(try Data(contentsOf: url) == output.data)
            #expect(try BackupArchive.read(Data(contentsOf: url), password: password).manifest == output.manifest)
        }
    }

    @Test("Yazılırken denetimden geçmeyen yedek eskisinin yerini almaz")
    func writtenDamaged() async throws {
        let (_, data) = try await project("A")
        let good = try BackupArchive.make(
            [.project(name: "A", folder: nil, content: .data(data))], settings: settings, appVersion: "1.3.0", appBuild: "11"
        )
        let bad = BackupArchive.Output(data: Data(good.data.dropLast(10)), manifest: good.manifest, skipped: [])
        try await withFolder { folder in
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("Yedek.projemacbackup")
            try Data("eski".utf8).write(to: url)
            #expect(throws: BackupError.damaged) { try BackupArchive.write(bad, to: url) }
            #expect(try Data(contentsOf: url) == Data("eski".utf8))
        }
    }

    @Test("Yanlış parola, bozuk, kesilmiş, yabancı ve daha yeni dosyalar reddedilir")
    func rejected() async throws {
        let (_, data) = try await project("A")
        let source = BackupSource.project(name: "A", folder: nil, content: .data(data))
        let plain = try make([source]), secret = try make([source], password: "parola-1")
        #expect(throws: BackupError.needsPassword) { try BackupArchive.read(secret) }
        #expect(throws: BackupError.wrongPassword) { try BackupArchive.read(secret, password: "parola-2") }
        #expect(throws: BackupError.notABackup) { try BackupArchive.read(Data("metin".utf8)) }
        for backup in [plain, secret] {
            var changed = backup
            changed[changed.count / 2] ^= 1
            #expect(throws: BackupError.damaged) { try BackupArchive.read(changed, password: "parola-1") }
            #expect(throws: BackupError.damaged) { try BackupArchive.read(backup.dropLast(1000), password: "parola-1") }
        }
        // Sağlama toplamı düzeltilmiş olsa da dosyanın kendi özeti ve şifreleme mührü tutmaz
        var changed = plain
        changed[changed.count - 100] ^= 1
        #expect(throws: BackupError.damaged) { try BackupArchive.read(resealed(changed)) }
        let marker = Data("\"format\":1".utf8)
        var newer = plain
        newer.replaceSubrange(try #require(newer.range(of: marker)), with: Data("\"format\":9".utf8))
        #expect(throws: BackupError.newerVersion) { try BackupArchive.read(resealed(newer)) }
    }

    @Test("Yedekteki adlar klasörün dışına çıkamaz", arguments: ["../../kötü", "/etc/passwd", "a/b:c\\d", "...", "", "x.mproj", String(repeating: "ş", count: 400)])
    func names(raw: String) {
        let name = BackupArchive.safeName(raw)
        #expect(!name.contains("/") && !name.contains(":") && !name.hasPrefix(".") && name.hasSuffix(".mproj") && name.utf8.count <= 206)
        #expect(BackupArchive.safeName(name) == name)
    }

    @Test("Değiştirilmiş bir dosya adı kabul edilmez")
    func forgedName() async throws {
        let (_, data) = try await project("A")
        var forged = try make([.project(name: "AAAAAAAA", folder: nil, content: .data(data))])
        forged.replaceSubrange(try #require(forged.range(of: Data("AAAAAAAA.mproj".utf8))), with: Data("../../AA.mproj".utf8))
        #expect(throws: BackupError.damaged) { try BackupArchive.read(resealed(forged)) }
    }

    @Test("Proje olmayan dosya yedeğe alınmaz; güvenlik yedeği onu atlar")
    func unusable() async throws {
        let (_, data) = try await project("A")
        let sources: [BackupSource] = [
            .project(name: "Bozuk", folder: nil, content: .data(Data("metin".utf8))), .project(name: "A", folder: nil, content: .data(data)),
            .project(name: "Yok", folder: nil, content: .file(URL(fileURLWithPath: "/yok.mproj")))
        ]
        #expect(throws: BackupError.unusableProject("Bozuk.mproj")) { try make(sources) }
        let output = try BackupArchive.make(sources, settings: settings, appVersion: "1", appBuild: "1", skipsUnreadable: true)
        #expect(output.skipped == ["Bozuk.mproj", "Yok.mproj"] && output.manifest.entries.map(\.name) == ["A.mproj"])
    }

    @Test("Eski tablo yapısındaki proje yedeklenir ve değişmeden geri gelir")
    func oldSchema() async throws {
        try await withFolder { folder in
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("eski.mproj")
            do {
                let queue = try DatabaseQueue(path: url.path)
                var old = DatabaseMigrator()
                V1_InitialSchema.register(in: &old)
                try old.migrate(queue)
                try await queue.write { try $0.execute(sql: "INSERT INTO projects (id, name, start_date, default_calendar_id, created_at, updated_at) VALUES ('p', 'Eski', 1, 'c', 1, 1)") }
            }
            let contents = try BackupArchive.read(make([.project(name: "eski", folder: nil, content: .file(url))]))
            #expect(try contents.projects[0].entry.projectName == "Eski" && contents.projects[0].data == Data(contentsOf: url))
        }
    }

    @Test("Var olan dosyalar değişmez; aynı içerik yinelenmez, farklı içerik numara alır")
    func existingFiles() async throws {
        let (_, data) = try await project("A")
        let contents = try BackupArchive.read(make([.project(name: "A", folder: nil, content: .data(data))]))
        try await withFolder { folder in
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let existing = folder.appendingPathComponent("A.mproj")
            try Data("başka".utf8).write(to: existing)
            let first = try await BackupRestore.restore(contents, to: folder) {}
            #expect(first.renamed == 1 && first.written.map(\.lastPathComponent) == ["A 2.mproj"])
            let second = try await BackupRestore.restore(contents, to: folder) {}
            #expect(second.unchanged == 1 && second.written.isEmpty)
            #expect(try Data(contentsOf: existing) == Data("başka".utf8))
        }
    }

    @Test("Ayarlar yazılamazsa geri yüklenen projeler de geri alınır")
    func rollback() async throws {
        let (_, data) = try await project("A")
        let contents = try BackupArchive.read(make([.project(name: "A", folder: nil, content: .data(data))]))
        try await withFolder { folder in
            await #expect(throws: CocoaError.self) {
                try await BackupRestore.restore(contents, to: folder) { throw CocoaError(.fileWriteNoPermission) }
            }
            #expect(!FileManager.default.fileExists(atPath: folder.path), "Yeni açılan klasör de kalmamalı")
        }
    }
}
