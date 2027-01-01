import Foundation

public enum SearchText {
    /// Case and accent insensitive form for comparing text: "İnşaat", "inşaat" and "INSAAT" are equal.
    public static func normalize(_ text: String) -> String {
        text.lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "ı", with: "i")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
