import Foundation

/// How a home row shows a price: what the shopper pays, and what it was before when the store marks
/// the product down.
///
/// The struck-through price is never the only signal that something is reduced. The paying price is
/// drawn in the sale colour as well, and the accessibility label says the old price in words, so the
/// markdown survives both a greyscale screen and a screen reader.
enum HomePrice {
    struct Display: Equatable, Sendable {
        let price: String
        let wasPrice: String?

        var isReduced: Bool { wasPrice != nil }

        func accessibilityLabel(for title: String) -> String {
            guard let wasPrice else { return "\(title), \(price)" }
            return "\(title), \(price), was \(wasPrice)"
        }
    }

    static func display(price: Decimal, compareAt: Decimal?) -> Display {
        guard let compareAt, compareAt > price else {
            return Display(price: Money.zar(price), wasPrice: nil)
        }
        return Display(price: Money.zar(price), wasPrice: Money.zar(compareAt))
    }
}
