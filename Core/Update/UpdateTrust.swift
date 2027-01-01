import CryptoKit
import Foundation
import Security

/// Who may publish updates for this copy of the app. GitHub's checksum only shows that the download is complete; these
/// two show that it comes from the publisher, even when somebody else can write to the repository.
public struct UpdateTrust: Sendable {
    /// Ed25519, from the app's Info.plist. With a key every update needs a signature that matches it.
    public var publicKey: Data?
    /// Of the Developer ID that signed this copy. Updates then have to come from the same team.
    public var teamIdentifier: String?

    public static let keyName = "ProjeMACUpdateKey"
    private static let maxSignatureSize = 1024

    public init(publicKey: Data? = nil, teamIdentifier: String? = nil) {
        self.publicKey = publicKey
        self.teamIdentifier = teamIdentifier
    }

    /// What the running app was built with. An unreadable key stays a key that nothing matches.
    public static var ofThisApp: UpdateTrust {
        let text = Bundle.main.object(forInfoDictionaryKey: keyName) as? String
        return UpdateTrust(publicKey: text.map { Data(base64Encoded: $0) ?? Data() }, teamIdentifier: runningTeam)
    }

    private static var runningTeam: String? {
        var code: SecCode?
        var file: SecStaticCode?
        var info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &file) == errSecSuccess, let file,
              SecCodeCopySigningInformation(file, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }

    /// What is signed: the checksum, so that the signing tool need not know anything else about the file.
    static func message(sha256: String) -> Data { Data("ProjeMAC update\n\(sha256.lowercased())\n".utf8) }

    /// `signature` is the content of the `.sig` file. Call it after the checksum of the download was compared.
    public func verify(sha256: String, signature: Data?) throws {
        guard let publicKey else { return }
        guard let signature, signature.count <= Self.maxSignatureSize,
              let raw = Data(base64Encoded: String(decoding: signature, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: publicKey),
              key.isValidSignature(raw, for: Self.message(sha256: sha256))
        else { throw UpdateError.untrustedPublisher }
    }

    /// For `codesign -R`; nil when this copy has no publisher to compare with.
    var requirement: String? {
        guard let teamIdentifier else { return nil }
        // Anything else could change the meaning of the requirement, and matches no team
        let isPlain = !teamIdentifier.isEmpty && teamIdentifier.utf8.allSatisfy { (48...57).contains($0) || (65...90).contains($0) }
        return isPlain ? "=anchor apple generic and certificate leaf[subject.OU] = \"\(teamIdentifier)\"" : "=never"
    }
}
