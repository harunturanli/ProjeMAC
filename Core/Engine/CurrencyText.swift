import Foundation

public enum CurrencyText {
    /// "₺35.000"; currencies without a known symbol keep their code: "CHF 35.000".
    public static func format(_ amount: Double, currencyCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.0f", amount)
        return symbol(for: currencyCode) + number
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
