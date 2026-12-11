import Foundation

/// The price bands the filter offers, in rand like the store.
enum PriceBand: String, CaseIterable, Identifiable, Sendable {
    case under150
    case from150To300
    case from300To500
    case over500

    var id: String { rawValue }

    var title: String {
        switch self {
        case .under150: "Under R150"
        case .from150To300: "R150 to R300"
        case .from300To500: "R300 to R500"
        case .over500: "Over R500"
        }
    }

    /// Bands meet at their lower edge and exclude their upper edge, so every amount falls in
    /// exactly one band.
    func contains(_ amount: Decimal) -> Bool {
        switch self {
        case .under150: amount < 150
        case .from150To300: amount >= 150 && amount < 300
        case .from300To500: amount >= 300 && amount < 500
        case .over500: amount >= 500
        }
    }
}

/// What the shopper has narrowed the catalogue to.
struct ProductFilter: Equatable, Sendable {
    var collectionHandle: String?
    var sizes: Set<String> = []
    var priceBand: PriceBand?
    var availableOnly: Bool = false

    static let none = ProductFilter()

    var isEmpty: Bool {
        collectionHandle == nil && sizes.isEmpty && priceBand == nil && availableOnly == false
    }

    /// How many parts of the filter are set, for the badge on the filter button.
    var activeCount: Int {
        var count = 0
        if collectionHandle != nil { count += 1 }
        if sizes.isEmpty == false { count += 1 }
        if priceBand != nil { count += 1 }
        if availableOnly { count += 1 }
        return count
    }

    /// True when the product matches every part of the filter. A size matches only when that size
    /// can actually be bought right now, not merely when the product offers it.
    func matches(_ product: Product) -> Bool {
        if let collectionHandle, product.collection.rawValue != collectionHandle {
            return false
        }
        if sizes.isEmpty == false {
            let stocked = Set(product.availableSizes)
            guard stocked.isDisjoint(with: sizes) == false else { return false }
        }
        if let priceBand, priceBand.contains(product.price) == false {
            return false
        }
        if availableOnly, product.hasStock == false {
            return false
        }
        return true
    }
}

/// How the shopper wants results ordered. Relevance keeps the order the store returned.
enum ProductSort: String, CaseIterable, Identifiable, Sendable {
    case relevance
    case priceLowToHigh
    case priceHighToLow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .relevance: "Relevance"
        case .priceLowToHigh: "Price: low to high"
        case .priceHighToLow: "Price: high to low"
        }
    }

    func sorted(_ products: [Product]) -> [Product] {
        switch self {
        case .relevance: products
        case .priceLowToHigh: products.sorted { $0.price < $1.price }
        case .priceHighToLow: products.sorted { $0.price > $1.price }
        }
    }
}
