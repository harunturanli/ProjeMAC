import Foundation
import GRDB
import os

/// An error whose text was written for the user, in the chosen language.
public protocol UserFacingError: LocalizedError {}

/// A problem explained to the user. `detail` only goes to the log.
public struct UserError: UserFacingError {
    public let message: String
    public let detail: String

    public init(_ message: String, detail: String = "") {
        self.message = message
        self.detail = detail
    }

    /// Explains an error before macOS shows it, for example while it opens a file.
    public init(_ error: any Error) {
        self.init(UserMessage.text(for: error), detail: String(reflecting: error))
    }

    public var errorDescription: String? { message }
    /// macOS shows its own sentence when a file cannot be opened or saved, and adds only this to it
    public var failureReason: String? { message }
}

/// Turns errors into sentences for the user. System and database texts are technical and follow the language of macOS,
/// not the one of the app, so they only go to the log.
public enum UserMessage {
    private static let log = Logger(subsystem: "com.projemac.app", category: "errors")

    public static func text(for error: any Error) -> String {
        // The details can contain file and task names, which macOS hides in its log
        log.error("\((error as NSError).domain, privacy: .public) \((error as NSError).code, privacy: .public): \(String(reflecting: error), privacy: .private)")
        return explain(error, depth: 0)
    }

    private static func explain(_ error: any Error, depth: Int) -> String {
        if let error = error as? any UserFacingError, let text = error.errorDescription { return text }
        if let error = error as? DatabaseError { return explain(error) }
        if let error = error as? URLError { return explain(error) }
        if error is DecodingError { return unexpectedContent }
        if let text = explainFile(error as NSError) { return text }
        // macOS often wraps the actual reason
        if depth < 4, let cause = (error as NSError).userInfo[NSUnderlyingErrorKey] as? any Error {
            return explain(cause, depth: depth + 1)
        }
        return L("Beklenmeyen bir sorun oluştu. Yeniden deneyin.")
    }

    private static func explain(_ error: DatabaseError) -> String {
        switch error.resultCode {
        case .SQLITE_FULL: return diskFull
        case .SQLITE_PERM, .SQLITE_READONLY, .SQLITE_CANTOPEN: return noPermission
        case .SQLITE_CORRUPT, .SQLITE_NOTADB: return damaged
        default: return L("Proje verileri okunamadı ya da yazılamadı.")
        }
    }

    private static func explain(_ error: URLError) -> String {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            return L("İnternet bağlantısı yok ya da kesildi.")
        case .timedOut:
            return L("Sunucu zamanında yanıt vermedi. Biraz sonra yeniden deneyin.")
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            return L("Sunucuya ulaşılamadı. İnternet bağlantınızı denetleyin.")
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateNotYetValid,
             .serverCertificateHasUnknownRoot, .clientCertificateRejected, .clientCertificateRequired:
            return L("Sunucuyla güvenli bağlantı kurulamadı.")
        default:
            return L("Bağlantı kurulamadı. Biraz sonra yeniden deneyin.")
        }
    }

    /// Nil when the error says nothing about files.
    private static func explainFile(_ error: NSError) -> String? {
        if error.domain == NSPOSIXErrorDomain {
            switch Int32(error.code) {
            case ENOSPC, EDQUOT: return diskFull
            case EACCES, EPERM, EROFS: return noPermission
            case ENOENT: return notFound
            default: return nil
            }
        }
        guard error.domain == NSCocoaErrorDomain else { return nil }
        switch CocoaError.Code(rawValue: error.code) {
        case .fileWriteOutOfSpace: return diskFull
        case .fileReadNoPermission, .fileWriteNoPermission, .fileWriteVolumeReadOnly: return noPermission
        case .fileNoSuchFile, .fileReadNoSuchFile: return notFound
        case .fileReadCorruptFile: return damaged
        case .fileReadInapplicableStringEncoding, .fileReadUnknownStringEncoding, .propertyListReadCorrupt: return unexpectedContent
        case .fileReadInvalidFileName, .fileWriteInvalidFileName: return L("Dosya adı kullanılamıyor. Başka bir ad seçin.")
        case .fileReadTooLarge: return L("Dosya açılamayacak kadar büyük.")
        default: return nil
        }
    }

    private static var diskFull: String { L("Diskte yeterli boş alan yok.") }
    private static var noPermission: String { L("Dosyaya ya da klasöre erişim izni yok. Başka bir yer seçin.") }
    private static var notFound: String { L("Dosya ya da klasör bulunamadı.") }
    private static var damaged: String { L("Dosya bozuk ya da bir ProjeMAC projesi değil.") }
    private static var unexpectedContent: String { L("İçerik beklenen biçimde değil.") }
}
