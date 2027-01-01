import Foundation

/// Reads a file the user has chosen, unless it is too large for the app to work with.
public enum ImportFile {
    public static func read(_ url: URL, limit: Int, options: Data.ReadingOptions = []) throws -> Data {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= limit else { throw tooLarge }
        let data = try Data(contentsOf: url, options: options)
        // It can have grown since
        guard data.count <= limit else { throw tooLarge }
        return data
    }

    static var tooLarge: CocoaError { CocoaError(.fileReadTooLarge) }

    public static func check(_ data: Data, limit: Int) throws { if data.count > limit { throw tooLarge } }
}
