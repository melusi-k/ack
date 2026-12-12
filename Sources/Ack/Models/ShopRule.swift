import Foundation

/// A shop: a rule over the live catalogue, not a collection the store happened to make.
///
/// Each shop is data. The rule is written next to it in plain words, and one function decides
/// whether a product qualifies, so changing the set is an edit here and no screen has to change.
/// There is deliberately no rules engine: a shop is a scope, a price ceiling and a stock rule, or it
/// is a collection handle, or it is not a shop.
struct ShopRule: Identifiable, Hashable, Sendable {
    /// What the drawer calls it.
    let title: String
    /// The collection the rule looks in, spelled the way the store spells it. Nil is the whole
    /// catalogue, which only one shop does.
    let scope: String?
    /// The highest price that qualifies, inclusive. Nil is any price.
    let maxPrice: Decimal?
    /// True when a product has to be buyable to appear.
    let inStockOnly: Bool
    /// The rule in words, for the next person: why a product is in this shop.
    let plainWords: String

    var id: String { title }

    /// True when the product belongs in this shop. The scope is the store's job, since the shop is
    /// read from that collection; this decides price and stock.
    func matches(_ product: Product) -> Bool {
        if let maxPrice, product.price > maxPrice { return false }
        if inStockOnly, product.hasStock == false { return false }
        return true
    }
}
