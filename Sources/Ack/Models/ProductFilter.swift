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

    #if DEBUG
    /// What this narrowing asked the shop for, in the words the debug line a capture photographs
    /// uses. Debug builds only.
    var captureDescription: String {
        var parts: [String] = []
        if sizes.isEmpty == false {
            parts.append("size \(sizes.sorted().joined(separator: "/"))")
        }
        if inStockOnly { parts.append("in stock only") }
        if let priceRange { parts.append(priceRange.title) }
        return parts.isEmpty ? "none" : parts.joined(separator: ", ")
    }
    #endif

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

    /// The single size the store can filter on itself. The store's product filter takes one option
    /// name and one value, and several filters are combined with AND, so two sizes at once cannot be
    /// asked for in one query.
    var storefrontSize: String? {
        guard sizes.count == 1, let size = sizes.first, size.isEmpty == false else { return nil }
        return size
    }

    /// True when this search belongs on the shop's own search connection rather than the products
    /// connection. The search query is the one the size filter needs, and it is the one the shop's
    /// storefront uses, so every shop-wide search with words goes there: a product must not change
    /// depending on which filter is on. A search inside a collection is scoped by the collection and
    /// keeps its own connection, and the search query requires words, so a filter on its own stays on
    /// the products connection.
    func usesShopSearch(text: String) -> Bool {
        collectionHandle == nil && storefrontQuery(text: text).isEmpty == false
    }

    /// True when the shop answers the shopper's words itself. A search inside a collection cannot
    /// send them: that connection takes no query, so the words are matched on the products that come
    /// back instead of being refused by the shop.
    func answersWordsAtStore(text: String) -> Bool {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard words.isEmpty == false else { return true }
        return collectionHandle == nil
    }

    /// True when the shop, rather than the app, can answer the size: one size chosen, words to search
    /// with, and no collection chosen. The store's `search` query is the only product connection that
    /// takes `productFilters`, and it requires a query string, so the words are not optional here.
    func answersSizeAtStore(text: String) -> Bool {
        guard collectionHandle == nil, storefrontSize != nil else { return false }
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    /// The product filters the store applies itself, in the shape the Storefront API takes. Empty
    /// when there is no single size to ask for.
    func storefrontProductFilters() -> [StorefrontProductFilter] {
        guard let size = storefrontSize else { return [] }
        return [.size(size, optionName: Self.storefrontSizeOptionName)]
    }

    /// The filters a collection's own products connection can apply: the size as a variant option, the
    /// price range, and availability. The collection connection takes these, which is why a collection
    /// can answer a size exactly where the shop-wide products query cannot.
    func collectionProductFilters() -> [StorefrontProductFilter] {
        var filters: [StorefrontProductFilter] = []
        if let size = storefrontSize {
            filters.append(.size(size, optionName: Self.storefrontSizeOptionName))
        }
        if inStockOnly {
            filters.append(StorefrontProductFilter(available: true))
        }
        if let priceRange {
            filters.append(
                StorefrontProductFilter(
                    price: .init(
                        min: NSDecimalNumber(decimal: priceRange.minimum).doubleValue,
                        max: priceRange.maximum.map { NSDecimalNumber(decimal: $0).doubleValue }
                    )
                )
            )
        }
        return filters
    }

    /// What the store calls the option the app reads as a size. The app already matches a variant
    /// option by this name case-insensitively when it builds a product, so the same name goes to the
    /// store rather than a second spelling of it.
    static let storefrontSizeOptionName = "Size"

    /// The product query the store is asked for: the shopper's words plus the parts of the filter the
    /// store can answer itself. Price and availability are search terms the Storefront API documents,
    /// and the collection is sent as the collection the products are read from rather than as a term.
    ///
    /// Size is not a search term. A single size goes to the store as a variant option filter instead,
    /// on the search query that accepts one (see `storefrontProductFilters()`); the app still checks
    /// that the variant is in stock, because the filter matches the option, not the stock. Two sizes
    /// or a collection with a size keep the older path: a page of products is read and the size is
    /// checked on them, and the screen says how many products that covered.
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

/// The `ProductFilter` input the Storefront API takes. The store combines several filters with AND,
/// which is why there is one variant option here and not a list of sizes.
struct StorefrontProductFilter: Encodable, Equatable {
    struct VariantOption: Encodable, Equatable {
        let name: String
        let value: String
    }

    /// A price range. The store's own input takes floats and reads a missing maximum as no ceiling.
    struct Price: Encodable, Equatable {
        let min: Double
        let max: Double?
    }

    var variantOption: VariantOption? = nil
    var available: Bool? = nil
    var price: Price? = nil

    /// The one filter this app has always sent: a size, as a variant option.
    static func size(_ size: String, optionName: String) -> StorefrontProductFilter {
        StorefrontProductFilter(variantOption: .init(name: optionName, value: size))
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
