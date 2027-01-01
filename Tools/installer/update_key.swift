// The key that signs updates. The private half stays in the login keychain of the publisher and never goes into the
// repository or to GitHub; the public half is part of the app.
//
//   swift Tools/installer/update_key.swift create        makes the key once and writes update_public_key.txt
//   swift Tools/installer/update_key.swift sign <file>   writes <file>.sig, which is published next to the file
//
// Keep a copy of the keychain: without the private key installed versions accept no further updates.
// UPDATE_KEY_FILE names a file with the private key to use instead of the keychain, for example on another Mac.
import CryptoKit
import Foundation
import Security

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(1)
}

let publicKeyFile = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("update_public_key.txt")
let item: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ProjeMAC update signing key", kSecAttrAccount as String: "ed25519"
]

func storedKey() -> Curve25519.Signing.PrivateKey? {
    var data: Data?
    if let path = ProcessInfo.processInfo.environment["UPDATE_KEY_FILE"] {
        data = (try? String(contentsOfFile: path, encoding: .utf8)).flatMap { Data(base64Encoded: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    } else {
        var found: CFTypeRef?
        let query = item.merging([kSecReturnData as String: true]) { $1 }
        let status = SecItemCopyMatching(query as CFDictionary, &found)
        if status != errSecSuccess && status != errSecItemNotFound { fail("The keychain refused access (\(status)).") }
        data = found as? Data
    }
    return data.flatMap { try? Curve25519.Signing.PrivateKey(rawRepresentation: $0) }
}

func publicKey() -> Curve25519.Signing.PublicKey? {
    (try? String(contentsOf: publicKeyFile, encoding: .utf8))
        .flatMap { Data(base64Encoded: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        .flatMap { try? Curve25519.Signing.PublicKey(rawRepresentation: $0) }
}

let arguments = CommandLine.arguments.dropFirst()
switch arguments.first {
case "create":
    guard storedKey() == nil, !FileManager.default.fileExists(atPath: publicKeyFile.path) else { fail("There is a key already. Installed versions depend on it.") }
    let key = Curve25519.Signing.PrivateKey()
    let status = SecItemAdd(item.merging([kSecValueData as String: key.rawRepresentation]) { $1 } as CFDictionary, nil)
    guard status == errSecSuccess else { fail("The key could not be stored in the keychain (\(status)).") }
    try Data((key.publicKey.rawRepresentation.base64EncodedString() + "\n").utf8).write(to: publicKeyFile)
    print("Created. Commit \(publicKeyFile.lastPathComponent); the private key is in your login keychain.")
case "sign" where arguments.count == 2:
    guard let key = storedKey() else { fail("No private key. Run `create` first.") }
    guard let known = publicKey(), known.rawRepresentation == key.publicKey.rawRepresentation else {
        fail("The private key does not belong to \(publicKeyFile.lastPathComponent).")
    }
    let file = URL(fileURLWithPath: arguments.last!)
    let hash = SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe)).map { String(format: "%02x", $0) }.joined()
    // The same text as in UpdateTrust.message
    let signature = try key.signature(for: Data("ProjeMAC update\n\(hash)\n".utf8))
    try Data((signature.base64EncodedString() + "\n").utf8).write(to: file.appendingPathExtension("sig"))
    print("Signed \(file.lastPathComponent)")
default:
    fail("Usage: update_key.swift create | sign <file>")
}
