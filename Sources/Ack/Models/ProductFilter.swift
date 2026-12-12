import Foundation

/// How the shopper wants the results ordered. Relevance is the store's own order for the words they
/// typed; the price orders are theirs, and are applied the same way on the live store and the fixture.
enum ProductSort: String, CaseIterable, Identifiable, Sendable, Codable {
    case relevance
    case priceLowToHigh
    case priceHighToLow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .relevance: "Most relevant"
        case .priceLowToHigh: "Price: low to high"
        case .priceHighToLow: "Price: high to low"
        }
    }

    /// The Storefront sort key for this order. Relevance only means something to the store when
    /// there are words to be relevant to, so a relevance search with no query leaves the store's own
    /// order alone.
    func storefrontSortKey(isSearching: Bool) -> String? {
        switch self {
        case .relevance: return isSearching ? "RELEVANCE" : nil
        case .priceLowToHigh, .priceHighToLow: return "PRICE"
        }
    }

    /// True when the store has to sort descending to produce this order.
    var isDescending: Bool { self == .priceHighToLow }
}

/// A rand price range. `maximum` is optional so "R500 and up" does not have to invent a ceiling.
struct PriceRange: Equatable, Hashable, Sendable {
    let minimum: Decimal
    let maximum: Decimal?

    init(minimum: Decimal, maximum: Decimal? = nil) {
        self.minimum = minimum
        self.maximum = maximum
    }

    func contains(_ price: Decimal) -> Bool {
        guard price >= minimum else { return false }
        guard let maximum else { return true }
        return price <= maximum
    }

    /// The range as the shopper reads it, in rand.
    var title: String {
        guard let maximum else { return "\(Money.zar(minimum)) and up" }
        return "\(Money.zar(minimum)) - \(Money.zar(maximum))"
    }
}

/// The narrowing a shopper can put on the catalogue. Each part stands on its own, and all of them can
/// be used together with a search query.
struct ProductFilter: Equatable, Sendable {
    var collectionHandle: String?
    var sizes: Set<String> = []
    var priceRange: PriceRange?
    var inStockOnly: Bool = false
    var sort: ProductSort = .relevance

    /// True when nothing narrows the results, so a screen can say so instead of "0 filters".
    var isClear: Bool {
        collectionHandle == nil && sizes.isEmpty && priceRange == nil && inStockOnly == false
    }

    /// How many filters are narrowing the results, for the count beside the filter control.
    var activeCount: Int {
        var count = 0
        if collectionHandle != nil { count += 1 }
        if sizes.isEmpty == false { count += 1 }
        if priceRange != nil { count += 1 }
        if inStockOnly { count += 1 }
        return count
    }

    /// Drops every filter and keeps the chosen order: clearing filters must not silently reorder the
    /// results the shopper is looking at.
    mutating func clear() {
        collectionHandle = nil
        sizes = []
        priceRange = nil
        inStockOnly = false
    }

    mutating func toggleSize(_ size: String) {
        if sizes.contains(size) {
            sizes.remove(size)
        } else {
            sizes.insert(size)
        }
    }

    /// True when a product survives this filter. A size matches only a variant that is in stock:
    /// offering a size is not the same as having one left.
    func matches(_ product: Product) -> Bool {
        // The handle is the store's, not one of the app's themed departments: a product belongs to a
        // collection when the store says so, and it can belong to several at once.
        if let collectionHandle, product.collectionHandles.contains(collectionHandle) == false {
            return false
        }
        if inStockOnly, product.hasStock == false {
            return false
        }
        if let priceRange, priceRange.contains(product.price) == false {
            return false
        }
        if sizes.isEmpty == false, product.hasStock(in: sizes) == false {
            return false
        }
        return true
    }

    /// The product query the store is asked for: the shopper's words plus the parts of the filter the
    /// store can answer itself. Price and availability are search terms the Storefront API documents,
    /// and the collection is sent as the collection the products are read from rather than as a term.
    ///
    /// Size is not here. The Storefront product query has no term that means "a variant of this size
    /// that is in stock", so a size is checked on the products the store returns, in
    /// `Product.hasStock(in:)`. A search that filters by size therefore asks for more products than a
    /// search without one, and the screen reports how many it is showing.
    func storefrontQuery(text: String) -> String {
        var parts: [String] = []
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if words.isEmpty == false {
            parts.append(words)
        }
        if inStockOnly {
            parts.append("available_for_sale:true")
        }
        if let priceRange {
            parts.append("variants.price:>=\(Self.queryAmount(priceRange.minimum))")
            if let maximum = priceRange.maximum {
                parts.append("variants.price:<=\(Self.queryAmount(maximum))")
            }
        }
        return parts.joined(separator: " AND ")
    }

    /// A decimal amount as the search syntax wants it: no grouping and a full stop for the separator.
    private static func queryAmount(_ amount: Decimal) -> String {
        NSDecimalNumber(decimal: amount).stringValue
    }
}

extension Product {
    /// True when one of these sizes is in stock. A product that lists the size but has none of it
    /// left does not match.
    func hasStock(in sizes: Set<String>) -> Bool {
        if variants.isEmpty {
            return isAvailable && self.sizes.contains { sizes.contains($0) }
        }
        return variants.contains { variant in
            guard let size = variant.size else { return false }
            return sizes.contains(size) && variant.isAvailable
        }
    }
}

extension Array where Element == Product {
    /// The products in the order the shopper asked for. Relevance keeps the store's order, so the
    /// array comes back untouched for that case.
    func ordered(by sort: ProductSort) -> [Product] {
        switch sort {
        case .relevance:
            return self
        case .priceLowToHigh:
            return sorted { $0.price < $1.price }
        case .priceHighToLow:
            return sorted { $0.price > $1.price }
        }
    }
}
