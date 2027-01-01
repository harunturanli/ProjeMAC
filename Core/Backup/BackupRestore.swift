import Foundation

/// Puts the projects of a backup into a folder: all of them or, after any problem, none.
public enum BackupRestore {
    public struct Result: Sendable {
        public var written: [URL] = []
        /// Already in the folder with the same content
        public var unchanged = 0
        /// Written under another name, because a different file has theirs
        public var renamed = 0
    }

    /// Never replaces a file. `applySettings` comes last; when it fails, the projects are taken out again.
    public static func restore(
        _ contents: BackupArchive.Contents, to folder: URL, progress: @Sendable (Double) -> Void = { _ in },
        applySettings: @MainActor @Sendable () throws -> Void
    ) async throws -> Result {
        let fm = FileManager.default
        let isNewFolder = !fm.fileExists(atPath: folder.path)
        // In the same folder, so that moving the files at the end cannot run out of space half way
        let staging = folder.appendingPathComponent(".ProjeMAC-restore-\(UUID().uuidString)", isDirectory: true)
        var result = Result()
        do {
            try fm.createDirectory(at: staging, withIntermediateDirectories: true)
            var moves: [(from: URL, to: URL)] = []
            var taken = Set<String>()
            for (i, project) in contents.projects.enumerated() {
                try Task.checkCancellation()
                let base = String(project.entry.name.dropLast(".mproj".count))
                var number = 1
                var target = folder.appendingPathComponent(project.entry.name)
                var isThere = false
                // Names are compared without case, like the disk does
                while taken.contains(target.lastPathComponent.lowercased()) || fm.fileExists(atPath: target.path) {
                    if (try? Data(contentsOf: target)) == project.data {
                        isThere = true
                        break
                    }
                    number += 1
                    target = folder.appendingPathComponent("\(base) \(number).mproj")
                }
                if isThere {
                    result.unchanged += 1
                } else {
                    let file = staging.appendingPathComponent("\(i).mproj")
                    try project.data.write(to: file)
                    guard BackupArchive.digest(try Data(contentsOf: file)) == project.entry.sha256 else { throw CocoaError(.fileWriteUnknown) }
                    moves.append((file, target))
                    taken.insert(target.lastPathComponent.lowercased())
                    if number > 1 { result.renamed += 1 }
                }
                progress(Double(i + 1) / Double(contents.projects.count) * 0.9)
            }
            for move in moves {
                // Fails when a file has appeared there in the meantime
                try fm.moveItem(at: move.from, to: move.to)
                result.written.append(move.to)
            }
            try await applySettings()
        } catch {
            for url in result.written { try? fm.removeItem(at: url) }
            try? fm.removeItem(at: staging)
            if isNewFolder, (try? fm.contentsOfDirectory(atPath: folder.path))?.isEmpty == true { try? fm.removeItem(at: folder) }
            throw error
        }
        try? fm.removeItem(at: staging)
        progress(1)
        return result
    }
}
