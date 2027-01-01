import Testing
@testable import ProjeMACCore

@Suite("Para Birimi Yazımı")
struct CurrencyTextTests {
    @Test("Simge ve Türkçe binlik ayırıcı kullanılır", arguments: [
        ("TRY", 35_000.0, "₺35.000"), ("USD", 1_250.4, "$1.250"), ("EUR", 0, "€0"), ("CHF", 999, "CHF 999")
    ])
    func format(code: String, amount: Double, expected: String) {
        #expect(CurrencyText.format(amount, currencyCode: code) == expected)
    }
}
