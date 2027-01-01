import CryptoKit
import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Güncelleme")
struct UpdateTests {
    private func version(_ text: String) throws -> AppVersion { try #require(AppVersion(text)) }

    @Test("Sürümler sayı olarak karşılaştırılır", arguments: [
        ("1.0.3", "1.0.4"), ("1.0.9", "1.0.10"), ("v1.9", "v2.0"), ("1.0", "1.0.1")
    ])
    func ordering(older: String, newer: String) throws {
        #expect(try version(older) < version(newer))
        #expect(try !(version(newer) < version(older)))
    }

    @Test("Eksik parça sıfır sayılır, geçersiz sürüm okunmaz")
    func parsing() throws {
        #expect(try version("1.0") == version("v1.0.0"))
        for bad in ["", "v", "1.x", "1..2", "1.0-beta", "-1"] { #expect(AppVersion(bad) == nil) }
    }

    private func json(digest: String?) -> Data {
        let asset = digest.map { #""digest":"\#($0)","# } ?? ""
        return Data(#"""
        {"tag_name":"v1.1.0","html_url":"https://github.com/o/r/releases/tag/v1.1.0",
         "body":"### Yenilikler\r\n- Tutar `₺5` ve [bağlantı](https://example.com)\r\n\r\n### Kurulum\r\n1. İndirin",
         "assets":[{"name":"baska.zip","browser_download_url":"https://example.com/z"},
                   {"name":"A.dmg",\#(asset)"browser_download_url":"https://github.com/o/r/A.dmg"}]}
        """#.utf8)
    }

    @Test("GitHub yanıtından sürüm, not ve özet okunur; kurulum adımları gösterilmez")
    func release() throws {
        let hash = String(repeating: "a1", count: 32)
        let release = try AppRelease(githubJSON: json(digest: "sha256:" + hash), assetName: "A.dmg")
        #expect(release.version == (try version("1.1.0")))
        #expect(release.sha256 == hash)
        #expect(release.downloadURL.lastPathComponent == "A.dmg")
        #expect(release.notes == "Yenilikler\n• Tutar ₺5 ve bağlantı")
        #expect(!release.notes.contains("Kurulum") && !release.notes.contains("İndirin"))
    }

    @Test("Özeti veya paketi olmayan sürüm önerilmez")
    func incompleteRelease() {
        #expect(throws: UpdateError.self) { try AppRelease(githubJSON: json(digest: nil), assetName: "A.dmg") }
        #expect(throws: UpdateError.self) {
            try AppRelease(githubJSON: json(digest: "sha256:" + String(repeating: "a", count: 64)), assetName: "yok.dmg")
        }
    }

    @Test("Atlanan sürüm kendiliğinden önerilmez, elle denetlenince önerilir") @MainActor
    func offering() throws {
        let old = try version("1.0.3"), new = try version("1.0.4")
        #expect(AppUpdater.shouldOffer(new, current: old, skipped: nil, userInitiated: false))
        #expect(!AppUpdater.shouldOffer(new, current: old, skipped: "1.0.4", userInitiated: false))
        #expect(AppUpdater.shouldOffer(new, current: old, skipped: "1.0.4", userInitiated: true))
        #expect(!AppUpdater.shouldOffer(old, current: old, skipped: nil, userInitiated: true))
        #expect(!AppUpdater.shouldOffer(old, current: new, skipped: nil, userInitiated: true))
    }

    @Test("Otomatik denetim günde bir kezdir ve kapatılabilir") @MainActor
    func schedule() throws {
        let name = "ProjeMAC-Test-Update" // sabit ad: her çalıştırma yeni bir tercih dosyası bırakmasın
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let now = Date()
        #expect(AppUpdater.isAutomaticCheckDue(in: defaults, now: now))
        defaults.set(now.addingTimeInterval(-3_600), forKey: AppUpdater.lastCheckKey)
        #expect(!AppUpdater.isAutomaticCheckDue(in: defaults, now: now))
        defaults.set(now.addingTimeInterval(-90_000), forKey: AppUpdater.lastCheckKey)
        #expect(AppUpdater.isAutomaticCheckDue(in: defaults, now: now))
        defaults.set(false, forKey: AppUpdater.automaticKey)
        #expect(!AppUpdater.isAutomaticCheckDue(in: defaults, now: now))
    }

    // MARK: Kurulum (geçici klasördeki sahte uygulamalarla)

    private func shell(_ tool: String, _ arguments: [String]) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = arguments
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        try #require(p.terminationStatus == 0)
    }

    private func makeApp(at url: URL, version: String) throws {
        let macOS = url.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: macOS.appendingPathComponent("Fake").path)
        let info: [String: Any] = [
            "CFBundleIdentifier": "test.fake", "CFBundleExecutable": "Fake",
            "CFBundlePackageType": "APPL", "CFBundleShortVersionString": version
        ]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: url.appendingPathComponent("Contents/Info.plist"))
        try shell("/usr/bin/codesign", ["--force", "--sign", "-", url.path])
    }

    private func installedVersion(_ app: URL) -> String? {
        NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }

    @Test("Paket doğrulanır, uygulama kapanınca eskisinin yerine geçer; yanlış paket kurulmaz")
    func install() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("ProjeMAC Test \(UUID().uuidString)")
        defer { try? fm.removeItem(at: root) }
        let target = root.appendingPathComponent("Kurulu/Fake.app")
        let source = root.appendingPathComponent("dmg")
        try makeApp(at: target, version: "1.0")
        try makeApp(at: source.appendingPathComponent("Fake.app"), version: "1.1")
        let dmg = root.appendingPathComponent("A.dmg")
        try shell("/usr/bin/hdiutil", ["create", "-volname", "Fake", "-srcfolder", source.path, "-format", "UDZO", dmg.path])

        let hash = SHA256.hash(data: try Data(contentsOf: dmg)).map { String(format: "%02x", $0) }.joined()
        try UpdateInstaller.verifyChecksum(of: dmg, sha256: hash)
        #expect(throws: UpdateError.self) { try UpdateInstaller.verifyChecksum(of: dmg, sha256: String(repeating: "0", count: 64)) }

        let new = try version("1.1")
        #expect(throws: UpdateError.self) {
            try UpdateInstaller.stage(diskImage: dmg, version: version("1.2"), bundleIdentifier: "test.fake", target: target)
        }
        #expect(throws: UpdateError.self) {
            try UpdateInstaller.stage(diskImage: dmg, version: new, bundleIdentifier: "test.other", target: target)
        }
        #expect(installedVersion(target) == "1.0")

        let staged = try UpdateInstaller.stage(diskImage: dmg, version: new, bundleIdentifier: "test.fake", target: target)
        let app = Process()
        app.executableURL = URL(fileURLWithPath: "/bin/sleep")
        app.arguments = ["2"]
        try app.run()
        let helper = try UpdateInstaller.installAfterExit(of: app.processIdentifier, staged, reopen: false)
        try await Task.sleep(for: .milliseconds(700))
        #expect(installedVersion(target) == "1.0", "Uygulama açıkken değiştirilmemeli")
        app.waitUntilExit()
        helper.waitUntilExit()
        #expect(helper.terminationStatus == 0)
        #expect(installedVersion(target) == "1.1")
        #expect(!fm.fileExists(atPath: staged.folder.path))
    }

    @Test("Yeni sürüm yerine konamazsa eskisi geri gelir")
    func rollback() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("ProjeMAC-Test-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: root) }
        let target = root.appendingPathComponent("Fake.app")
        try makeApp(at: target, version: "1.0")
        let folder = root.appendingPathComponent("stage")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let missing = StagedUpdate(app: folder.appendingPathComponent("new.app"), folder: folder, target: target)
        let done = Process()
        done.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        try done.run()
        done.waitUntilExit()
        try UpdateInstaller.installAfterExit(of: done.processIdentifier, missing, reopen: false).waitUntilExit()
        #expect(installedVersion(target) == "1.0")
    }
}
