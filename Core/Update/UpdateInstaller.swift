import CryptoKit
import Foundation

/// A verified new version waiting next to the installed app, on the same disk.
public struct StagedUpdate: Sendable {
    public let app: URL
    public let folder: URL
    public let target: URL
}

public enum UpdateInstaller {
    /// False for an app opened straight from the disk image, or kept in a folder the user cannot change.
    public static func canReplace(_ app: URL) -> Bool {
        let fm = FileManager.default
        return app.pathExtension == "app"
            && !app.path.contains("/AppTranslocation/")
            && fm.isWritableFile(atPath: app.path)
            && fm.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    public static func verifyChecksum(of file: URL, sha256: String) throws {
        let digest = SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe))
        guard digest.map({ String(format: "%02x", $0) }).joined() == sha256.lowercased() else {
            throw UpdateError.checksumMismatch
        }
    }

    /// Copies the app out of the disk image and checks that it is the expected, intact version from the same publisher.
    public static func stage(
        diskImage: URL, version: AppVersion, bundleIdentifier: String, target: URL, trust: UpdateTrust
    ) throws -> StagedUpdate {
        guard canReplace(target) else { throw UpdateError.notWritable }
        let fm = FileManager.default
        let folder = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: target, create: true)
        do {
            // Not inside `folder`: macOS denies reading a disk image mounted in the replacement directory.
            let mount = fm.temporaryDirectory.appendingPathComponent("ProjeMAC-update-\(UUID().uuidString)")
            try fm.createDirectory(at: mount, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: mount) }
            try run("/usr/bin/hdiutil", ["attach", diskImage.path, "-nobrowse", "-readonly", "-quiet", "-mountpoint", mount.path])
            defer { try? run("/usr/bin/hdiutil", ["detach", mount.path, "-force", "-quiet"]) }

            let found = try fm.contentsOfDirectory(at: mount, includingPropertiesForKeys: nil).first { $0.pathExtension == "app" }
            guard let found else { throw UpdateError.invalidPackage }
            let app = folder.appendingPathComponent("new.app")
            try run("/usr/bin/ditto", [found.path, app.path])

            let plist = try Data(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
            let info = try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any]
            guard info?["CFBundleIdentifier"] as? String == bundleIdentifier,
                  (info?["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init) == version
            else { throw UpdateError.invalidPackage }
            try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
            if let requirement = trust.requirement {
                do { try run("/usr/bin/codesign", ["--verify", "-R", requirement, app.path]) } catch UpdateError.invalidPackage {
                    throw UpdateError.untrustedPublisher
                }
            }
            return StagedUpdate(app: app, folder: folder, target: target)
        } catch {
            try? fm.removeItem(at: folder)
            throw error
        }
    }

    /// Starts a helper that waits until `pid` has quit, swaps the apps and opens the result.
    /// If the swap fails the old app is put back.
    @discardableResult
    public static func installAfterExit(of pid: Int32, _ update: StagedUpdate, reopen: Bool = true) throws -> Process {
        let script = """
        pid=$1; new=$2; target=$3; folder=$4; reopen=$5; n=0
        while kill -0 "$pid" 2>/dev/null; do
          n=$((n+1)); [ $n -gt 300 ] && exit 1
          sleep 0.2
        done
        if mv "$target" "$folder/old.app"; then
          mv "$new" "$target" || mv "$folder/old.app" "$target"
        fi
        [ -d "$target" ] || exit 1
        rm -rf "$folder"
        [ "$reopen" = 1 ] && /usr/bin/open "$target"
        exit 0
        """
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sh")
        helper.arguments = ["-c", script, "projemac-update", String(pid), update.app.path, update.target.path, update.folder.path, reopen ? "1" : "0"]
        helper.standardOutput = FileHandle.nullDevice
        helper.standardError = FileHandle.nullDevice
        try helper.run()
        return helper
    }

    private static func run(_ tool: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        try process.run()
        // Never leave the user in front of an endless progress window
        guard finished.wait(timeout: .now() + 60) == .success else {
            process.terminate()
            throw UpdateError.timedOut
        }
        guard process.terminationStatus == 0 else { throw UpdateError.invalidPackage }
    }
}
