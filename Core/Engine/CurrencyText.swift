import Foundation

public enum CurrencyText {
    /// "₺35.000", or "35.000 ₺" in German and French. Currencies without a known symbol keep their code: "CHF 35.000".
    public static func format(_ amount: Double, currencyCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = AppLanguage.current.locale
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.0f", amount)
        switch AppLanguage.current {
        case .turkish, .english: return symbol(for: currencyCode) + number
        case .german, .french: return number + "\u{A0}" + symbol(for: currencyCode).trimmingCharacters(in: .whitespaces)
        }
    }

    private static func symbol(for code: String) -> String {
        switch code {
        case "TRY": return "₺"
        case "USD": return "$"
        case "EUR": return "€"
        case "GBP": return "£"
        default: return code + " "
        }
    }
}
