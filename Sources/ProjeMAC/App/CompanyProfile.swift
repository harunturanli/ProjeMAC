import AppKit
import ProjeMACCore

/// Name of the user's own company, and the logo that new projects start with. Every project keeps its own copy of the
/// logo, so this one can be missing.
struct CompanyProfile: Equatable {
    var name = ""
    var logo: Data?
}

struct CompanyProfileStore {
    var defaults: UserDefaults = .standard
    var folder: URL = URL.applicationSupportDirectory.appending(path: Bundle.main.bundleIdentifier ?? "com.projemac.app")

    private static let nameKey = "companyName"
    private var logoURL: URL { folder.appending(path: "CompanyLogo.png") }

    func load() -> CompanyProfile {
        CompanyProfile(name: defaults.string(forKey: Self.nameKey) ?? "", logo: try? Data(contentsOf: logoURL))
    }

    func save(_ profile: CompanyProfile) throws {
        if let logo = profile.logo {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try logo.write(to: logoURL, options: .atomic)
        } else if FileManager.default.fileExists(atPath: logoURL.path) {
            try FileManager.default.removeItem(at: logoURL)
        }
        defaults.set(profile.name, forKey: Self.nameKey)
    }

    /// The image in a file as PNG, or the reason why it cannot be used.
    static func logo(from url: URL) throws -> Data {
        // Before reading it
        if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > LogoImage.maxFileSize { throw LogoImage.tooBig }
        let data = try Data(contentsOf: url)
        if let png = try LogoImage.checked(data) { return png }
        // Drawings have no pixels of their own
        let start = String(decoding: data.prefix(4096), as: UTF8.self)
        guard start.hasPrefix("%PDF") || start.range(of: "<svg", options: .caseInsensitive) != nil,
              let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else { throw notAnImage }
        let size = Letterhead.fit(width: image.size.width, height: image.size.height, in: CGSize(width: 1000, height: 1000))
        var rect = CGRect(origin: .zero, size: size)
        guard let png = image.cgImage(forProposedRect: &rect, context: nil, hints: nil).flatMap(LogoImage.png) else { throw notAnImage }
        return png
    }

    private static var notAnImage: UserError {
        UserError(L("Bu dosya kullanılabilir bir görsel değil. PNG, JPEG, HEIC, TIFF, GIF, BMP, WebP, SVG ya da PDF seçin."))
    }
}
