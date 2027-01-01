import Foundation

/// A dotted version such as "1.0.3" or "v1.2". Missing parts count as zero.
public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    public let parts: [Int]

    public init?(_ text: String) {
        let trimmed = text.hasPrefix("v") ? String(text.dropFirst()) : text
        let numbers = trimmed.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !numbers.isEmpty, numbers.allSatisfy({ ($0 ?? -1) >= 0 }) else { return nil }
        parts = numbers.compactMap { $0 }
    }

    public var description: String { parts.map(String.init).joined(separator: ".") }

    private func part(_ i: Int) -> Int { i < parts.count ? parts[i] : 0 }

    public static func == (a: AppVersion, b: AppVersion) -> Bool { !(a < b) && !(b < a) }

    public static func < (a: AppVersion, b: AppVersion) -> Bool {
        for i in 0..<max(a.parts.count, b.parts.count) where a.part(i) != b.part(i) {
            return a.part(i) < b.part(i)
        }
        return false
    }
}

/// The newest published version, read from GitHub's "latest release" answer.
public struct AppRelease: Sendable {
    public let version: AppVersion
    public let notes: String
    public let pageURL: URL
    public let downloadURL: URL
    /// Lowercase hex; the download is refused when it does not match.
    public let sha256: String

    private struct Payload: Decodable {
        struct Asset: Decodable {
            let name: String
            let digest: String?
            let browser_download_url: URL
        }
        let tag_name: String
        let html_url: URL
        let body: String?
        let assets: [Asset]
    }

    public init(githubJSON data: Data, assetName: String) throws {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard let version = AppVersion(payload.tag_name),
              let asset = payload.assets.first(where: { $0.name == assetName }),
              let digest = asset.digest?.lowercased(), digest.hasPrefix("sha256:"), digest.count == 71
        else { throw UpdateError.incompleteRelease }
        self.version = version
        notes = Self.newsOnly(payload.body ?? "")
        pageURL = payload.html_url
        downloadURL = asset.browser_download_url
        sha256 = String(digest.dropFirst(7))
    }

    /// Plain text without the installation steps, which do not apply when the app updates itself.
    static func newsOnly(_ markdown: String) -> String {
        var lines: [String] = []
        for raw in markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            if raw.hasPrefix("#") {
                let heading = raw.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces)
                if heading.hasPrefix("Kurulum") { break }
                lines.append(heading)
            } else {
                let line = raw.hasPrefix("- ") ? "• " + raw.dropFirst(2) : raw
                let text = try? AttributedString(
                    markdown: line,
                    options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
                )
                lines.append(text.map { String($0.characters) } ?? line)
            }
        }
        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public enum UpdateError: UserFacingError {
    case server(Int)
    case incompleteRelease
    case checksumMismatch
    case invalidPackage
    case timedOut
    case notWritable

    public var errorDescription: String? {
        switch self {
        case .server(let code): return L("GitHub yanıt vermedi (hata \(code)). Biraz sonra yeniden deneyin.")
        case .incompleteRelease: return L("Yayındaki sürümün bilgileri eksik.")
        case .checksumMismatch: return L("İndirilen dosya yayınlanan dosyayla eşleşmiyor, bu yüzden kurulmadı.")
        case .invalidPackage: return L("İndirilen paket doğrulanamadı, bu yüzden kurulmadı.")
        case .timedOut: return L("Paket zamanında açılamadı. Biraz sonra yeniden deneyin.")
        case .notWritable: return L("ProjeMAC bulunduğu yerde güncellenemiyor. Uygulamayı Applications klasörüne taşıyıp oradan açın.")
        }
    }
}
