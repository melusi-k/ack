import Foundation

enum Money {
    /// Formats an amount in South African rand, the store's trading currency.
    static func zar(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: "ZAR").locale(Locale(identifier: "en_ZA")))
    }
}
