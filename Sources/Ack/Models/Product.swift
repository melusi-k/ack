import Foundation

/// The storefront collections the app browses. The raw value is the Shopify collection handle.
enum ProductCollection: String, CaseIterable, Identifiable, Sendable, Codable {
    case womenswear
    case menswear
    case kids
    case homeware

    var id: String { rawValue }

    var title: String {
        switch self {
        case .womenswear: "Women"
        case .menswear: "Men"
        case .kids: "Kids"
        case .homeware: "Home"
        }
    }
}

/// A product as the app shows it. Prices are decimal rand amounts, never floating point.
struct Product: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let handle: String
    let title: String
    let collection: ProductCollection
    let price: Decimal
    let compareAtPrice: Decimal?
    let sizes: [String]
    let isAvailable: Bool

    init(
        id: String,
        handle: String,
        title: String,
        collection: ProductCollection,
        price: Decimal,
        compareAtPrice: Decimal? = nil,
        sizes: [String] = [],
        isAvailable: Bool = true
    ) {
        self.id = id
        self.handle = handle
        self.title = title
        self.collection = collection
        self.price = price
        self.compareAtPrice = compareAtPrice
        self.sizes = sizes
        self.isAvailable = isAvailable
    }

    /// True when the product cannot be added to the bag without a size.
    var requiresSize: Bool { !sizes.isEmpty }
}

extension Product {
    /// Placeholder catalogue used until the Storefront API credentials are supplied.
    /// These are representative garments, not live Ackermans stock or prices.
    static let sampleCatalogue: [Product] = [
        Product(id: "sample-1", handle: "wrap-dress", title: "Wrap dress", collection: .womenswear, price: 349.99, sizes: ["S", "M", "L"]),
        Product(id: "sample-2", handle: "cotton-tee", title: "Cotton crew tee", collection: .menswear, price: 129.99, sizes: ["S", "M", "L", "XL"]),
        Product(id: "sample-3", handle: "kids-hoodie", title: "Kids hoodie", collection: .kids, price: 199.99, sizes: ["3-4Y", "5-6Y", "7-8Y"]),
        Product(id: "sample-4", handle: "bath-towel", title: "Bath towel", collection: .homeware, price: 89.99),
        Product(id: "sample-5", handle: "denim-jacket", title: "Denim jacket", collection: .womenswear, price: 449.99, compareAtPrice: 599.99, sizes: ["S", "M", "L"]),
        Product(id: "sample-6", handle: "chino-shorts", title: "Chino shorts", collection: .menswear, price: 249.99, sizes: ["30", "32", "34", "36"], isAvailable: false),
        Product(id: "sample-7", handle: "school-socks", title: "School socks (3 pack)", collection: .kids, price: 59.99),
        Product(id: "sample-8", handle: "throw-blanket", title: "Woven throw", collection: .homeware, price: 299.99)
    ]
}
