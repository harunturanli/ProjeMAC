import Foundation

/// Amounts as typed by the user, in the notation of the app's language or the other one where that is unambiguous.
public enum NumberText {
    /// "1.500,50", "1,500.50", "1500,5" and "1500.5" are all understood. A single point before exactly
    /// three digits separates thousands, as Turkish writes it: "1.500" is one thousand five hundred. In English
    /// that holds for the comma instead.
    public static func parse(_ text: String) -> Double? {
        var s = text.filter { !$0.isWhitespace && !"₺%$€£".contains($0) }
        guard !s.isEmpty, s.allSatisfy({ $0.isASCII && ($0.isNumber || ".,-".contains($0)) }) else { return nil }
        let points = s.filter { $0 == "." }.count
        let commas = s.filter { $0 == "," }.count
        let isEnglish = AppLanguage.current == .english
        let isThousands = s.range(of: isEnglish ? #"^-?[1-9]\d{0,2},\d{3}$"# : #"^-?[1-9]\d{0,2}\.\d{3}$"#, options: .regularExpression) != nil
        let decimal: Character?
        if points > 0 && commas > 0 {
            decimal = (s.lastIndex(of: ".") ?? s.startIndex) > (s.lastIndex(of: ",") ?? s.startIndex) ? "." : ","
        } else if commas == 1 {
            decimal = isThousands ? nil : ","
        } else if points == 1 {
            decimal = isThousands ? nil : "."
        } else {
            decimal = nil
        }
        if let decimal, s.filter({ $0 == decimal }).count > 1 { return nil }
        let parts = decimal.map { s.split(separator: $0, omittingEmptySubsequences: false).map(String.init) } ?? [s]
        // What is left in front of the decimals may only be correctly grouped thousands
        if parts[0].contains(where: { ".,".contains($0) }),
           parts[0].range(of: #"^-?\d{1,3}([.,]\d{3})+$"#, options: .regularExpression) == nil { return nil }
        if parts.count > 1 && parts[1].contains(where: { ".,".contains($0) }) { return nil }
        s = parts[0].filter { !".,".contains($0) } + (parts.count > 1 ? "." + parts[1] : "")
        return Double(s)
    }

    /// "1.500,5" with at most two decimals; `parse` reads it back.
    public static func format(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = AppLanguage.current.locale
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    /// "%41", "41%" or "41 %", as the language writes it.
    public static func percent(_ value: Double) -> String {
        switch AppLanguage.current {
        case .turkish: return "%" + format(value)
        case .english: return format(value) + "%"
        case .german, .french: return format(value) + "\u{A0}%"
        }
    }
}
