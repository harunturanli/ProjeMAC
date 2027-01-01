import Foundation

/// A version such as "1.0.3", "v1.2" or "2.0.0-beta.1", ordered by the rules of Semantic Versioning 2.0.
/// Missing numbers count as zero; anything after "+" is only a note about the build and has no rank.
public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    public let parts: [Int]
    /// The pieces after "-"; empty for a stable version
    public let prerelease: [String]

    public var isStable: Bool { prerelease.isEmpty }

    public init?(_ text: String) {
        var rest = text.hasPrefix("v") ? text.dropFirst() : text[...]
        if let plus = rest.firstIndex(of: "+") {
            guard Self.pieces(rest[rest.index(after: plus)...]) != nil else { return nil }
            rest = rest[..<plus]
        }
        var labels: [String] = []
        if let dash = rest.firstIndex(of: "-") {
            guard let found = Self.pieces(rest[rest.index(after: dash)...]),
                  !found.contains(where: { Self.isNumber($0) && $0.count > 1 && $0.hasPrefix("0") }) else { return nil }
            labels = found
            rest = rest[..<dash]
        }
        let numbers = rest.split(separator: ".", omittingEmptySubsequences: false).map { Self.isNumber($0) ? Int($0) : nil }
        guard !numbers.contains(nil) else { return nil }
        parts = numbers.compactMap { $0 }
        prerelease = labels
    }

    public var description: String {
        parts.map(String.init).joined(separator: ".") + (isStable ? "" : "-" + prerelease.joined(separator: "."))
    }

    private static func isNumber(_ text: some StringProtocol) -> Bool {
        !text.isEmpty && text.utf8.allSatisfy { (48...57).contains($0) }
    }

    private static func pieces(_ text: Substring) -> [String]? {
        let all = text.split(separator: ".", omittingEmptySubsequences: false)
        let isValid = all.allSatisfy { piece in
            !piece.isEmpty && piece.unicodeScalars.allSatisfy { $0.isASCII && ($0.properties.isAlphabetic || $0.properties.numericType != nil || $0 == "-") }
        }
        return isValid ? all.map(String.init) : nil
    }

    private func part(_ i: Int) -> Int { i < parts.count ? parts[i] : 0 }

    public static func == (a: AppVersion, b: AppVersion) -> Bool { !(a < b) && !(b < a) }

    public static func < (a: AppVersion, b: AppVersion) -> Bool {
        for i in 0..<max(a.parts.count, b.parts.count) where a.part(i) != b.part(i) {
            return a.part(i) < b.part(i)
        }
        // 1.0.0-beta comes before 1.0.0
        if a.isStable || b.isStable { return !a.isStable && b.isStable }
        for (x, y) in zip(a.prerelease, b.prerelease) where x != y {
            switch (isNumber(x), isNumber(y)) {
            // Without leading zeros the longer number is the larger one, however long it is
            case (true, true): return x.count == y.count ? x < y : x.count < y.count
            case (true, false): return true
            case (false, true): return false
            // By ASCII code, not by the order of a language
            case (false, false): return x.utf8.lexicographicallyPrecedes(y.utf8)
            }
        }
        return a.prerelease.count < b.prerelease.count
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
    /// The publisher's signature, a small file next to the download
    public let signatureURL: URL?
    /// False for drafts and previews, which are never offered
    public let isStable: Bool

    private struct Payload: Decodable {
        struct Asset: Decodable {
            let name: String
            let digest: String?
            let browser_download_url: URL
        }
        let tag_name: String
        let html_url: URL
        let body: String?
        let draft: Bool?
        let prerelease: Bool?
        let assets: [Asset]
    }

    public init(githubJSON data: Data, repository: String, assetName: String) throws {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard let version = AppVersion(payload.tag_name),
              let asset = payload.assets.first(where: { $0.name == assetName }),
              let digest = asset.digest?.lowercased(), digest.hasPrefix("sha256:"), digest.count == 71
        else { throw UpdateError.incompleteRelease }
        let signature = payload.assets.first { $0.name == assetName + ".sig" }?.browser_download_url
        guard ([payload.html_url, asset.browser_download_url] + [signature].compactMap { $0 }).allSatisfy({ Self.isTrusted($0, repository: repository) }) else {
            throw UpdateError.untrustedSource
        }
        self.version = version
        isStable = payload.draft != true && payload.prerelease != true && version.isStable
        notes = Self.newsOnly(payload.body ?? "")
        pageURL = payload.html_url
        downloadURL = asset.browser_download_url
        signatureURL = signature
        sha256 = String(digest.dropFirst(7))
    }

    /// Only pages and files of the app's own repository, over HTTPS.
    static func isTrusted(_ url: URL, repository: String) -> Bool {
        isTrustedHost(url) && url.host()?.lowercased() == "github.com" && !url.pathComponents.contains("..")
            && url.path.lowercased().hasPrefix("/\(repository.lowercased())/")
    }

    /// GitHub itself and the servers it sends downloads to.
    public static func isTrustedHost(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", url.user() == nil, url.port == nil || url.port == 443, let host = url.host()?.lowercased() else {
            return false
        }
        return ["github.com", "api.github.com"].contains(host) || host.hasSuffix(".githubusercontent.com")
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

public enum UpdateError: UserFacingError, Equatable {
    case server(Int)
    case incompleteRelease
    case untrustedSource
    case untrustedPublisher
    case checksumMismatch
    case invalidPackage
    case timedOut
    case notWritable

    public var errorDescription: String? {
        switch self {
        case .server(let code): return L("GitHub yanıt vermedi (hata \(code)). Biraz sonra yeniden deneyin.")
        case .incompleteRelease: return L("Yayındaki sürümün bilgileri eksik.")
        case .untrustedSource: return L("Güncelleme güvenilir bir adresten gelmiyor, bu yüzden indirilmedi.")
        case .untrustedPublisher: return L("Güncellemenin ProjeMAC'in yayıncısından geldiği doğrulanamadı, bu yüzden kurulmadı.")
        case .checksumMismatch: return L("İndirilen dosya yayınlanan dosyayla eşleşmiyor, bu yüzden kurulmadı.")
        case .invalidPackage: return L("İndirilen paket doğrulanamadı, bu yüzden kurulmadı.")
        case .timedOut: return L("Paket zamanında açılamadı. Biraz sonra yeniden deneyin.")
        case .notWritable: return L("ProjeMAC bulunduğu yerde güncellenemiyor. Uygulamayı Applications klasörüne taşıyıp oradan açın.")
        }
    }
}
