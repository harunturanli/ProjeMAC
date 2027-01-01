import Foundation

public enum CurrencyText {
    /// "₺35.000", or "35.000 ₺" in German and French. Currencies without a known symbol keep their code: "CHF 35.000".
    /// This is how the app's language writes it; a project uses its own `RegionalFormat`.
    public static func format(_ amount: Double, currencyCode: String) -> String {
        RegionalFormat().money(amount, currencyCode: currencyCode)
    }

    static func symbol(for code: String) -> String {
        switch code {
        case "TRY": return "₺"
        case "USD": return "$"
        case "EUR": return "€"
        case "GBP": return "£"
        default: return code + " "
        }
    }
}
