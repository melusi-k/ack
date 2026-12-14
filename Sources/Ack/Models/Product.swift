import Foundation

/// The department a product is themed as. It is not the product's identity in the store: identity is
/// the store's own collection handles, carried on `Product.collectionHandles`.
///
/// `.other` is where a product lands when the store files it under a collection this app does not
/// model yet. It keeps the product visible and themed neutrally instead of guessing a department.
enum ProductCollection: String, CaseIterable, Identifiable, Sendable, Codable {
    case womenswear
    case menswear
    case kids
    case homeware
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .womenswear: "Women"
        case .menswear: "Men"
        case .kids: "Kids"
        case .homeware: "Home"
        case .other: "Other"
        }
    }

    /// The collections the app offers as navigation. `.other` is a decoding fallback, not a department.
    static var browsable: [ProductCollection] { allCases.filter { $0 != .other } }
}

/// One buyable variant of a product: its size, its own availability, and the quantity the store
/// reports when it reports one.
struct ProductVariant: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let size: String?
    let isAvailable: Bool
    let quantityAvailable: Int?

    init(id: String, size: String?, isAvailable: Bool, quantityAvailable: Int? = nil) {
        self.id = id
        self.size = size
        self.isAvailable = isAvailable
        self.quantityAvailable = quantityAvailable
    }
}

/// A product as the app shows it. Prices are decimal rand amounts, never floating point.
struct Product: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let handle: String
    let title: String
    let collection: ProductCollection
    /// Every store collection handle this product belongs to, spelled the way the store spells them.
    /// This is what a collection selection is matched against; `collection` only picks a tile colour.
    let collectionHandles: [String]
    let price: Decimal
    let compareAtPrice: Decimal?
    let sizes: [String]
    let isAvailable: Bool
    let descriptionText: String
    /// The description as the store wrote it, breaks and all. Nil when the store sent only the flat
    /// field, which is what the sample catalogue does.
    let descriptionHTML: String?
    let imageURL: URL?
    /// Every photo the store has for this product, in the store's order. Nil or empty when the store
    /// sent only the featured image, which is what the sample catalogue does.
    let imageURLs: [URL]?
    let variants: [ProductVariant]

    init(
        id: String,
        handle: String,
        title: String,
        collection: ProductCollection,
        collectionHandles: [String]? = nil,
        price: Decimal,
        compareAtPrice: Decimal? = nil,
        sizes: [String] = [],
        isAvailable: Bool = true,
        descriptionText: String = "",
        descriptionHTML: String? = nil,
        imageURL: URL? = nil,
        imageURLs: [URL]? = nil,
        variants: [ProductVariant] = []
    ) {
        self.id = id
        self.handle = handle
        self.title = title
        self.collection = collection
        self.collectionHandles = collectionHandles ?? [collection.rawValue]
        self.price = price
        self.compareAtPrice = compareAtPrice
        self.sizes = sizes
        self.isAvailable = isAvailable
        self.descriptionText = descriptionText
        self.descriptionHTML = descriptionHTML
        self.imageURL = imageURL ?? imageURLs?.first
        self.imageURLs = imageURLs
        self.variants = variants
    }

    /// The photos to page through: the store's full list when it sent one, and the featured image on
    /// its own when it did not.
    var photoURLs: [URL] {
        let listed = imageURLs ?? []
        if listed.isEmpty == false { return listed }
        return [imageURL].compactMap { $0 }
    }

    /// The description at the store's own breaks, ready to draw block by block.
    var descriptionBlocks: [ProductDescriptionBlock] {
        ProductDescription.blocks(html: descriptionHTML, text: descriptionText)
    }

    /// True when the product cannot be added to the bag without a size.
    var requiresSize: Bool { sizes.isEmpty == false }

    /// Sizes that can be added right now. Falls back to the size list when the store sent no
    /// variants, so a product without variant detail is not silently treated as sold out.
    var availableSizes: [String] {
        guard variants.isEmpty == false else {
            return isAvailable ? sizes : []
        }
        return variants.filter(\.isAvailable).compactMap(\.size)
    }

    /// True when at least one variant can be bought.
    var hasStock: Bool {
        guard variants.isEmpty == false else { return isAvailable }
        return variants.contains(where: \.isAvailable)
    }
}

#if DEBUG
extension Product {
    /// A copy of this product at another price. Debug builds only: it exists so the capture of a
    /// saved list can show a price that moved since the shopper saved it.
    func atPriceForCapture(_ price: Decimal) -> Product {
        Product(
            id: id,
            handle: handle,
            title: title,
            collection: collection,
            collectionHandles: collectionHandles,
            price: price,
            compareAtPrice: compareAtPrice,
            sizes: sizes,
            isAvailable: isAvailable,
            descriptionText: descriptionText,
            descriptionHTML: descriptionHTML,
            imageURL: imageURL,
            imageURLs: imageURLs,
            variants: variants
        )
    }
}
#endif
