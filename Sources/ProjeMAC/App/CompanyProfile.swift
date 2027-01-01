import AppKit
import ProjeMACCore

/// Name and logo of the user's own company. They belong to this Mac, not to a project.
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

    /// Nil when the file is not an image.
    static func logo(from url: URL) -> Data? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        if let png = LogoImage.png(from: data) { return png }
        // Drawings such as SVG and PDF have no pixels of their own
        guard let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = 1000 / max(image.size.width, image.size.height)
        var rect = CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil).flatMap(LogoImage.png)
    }
}
