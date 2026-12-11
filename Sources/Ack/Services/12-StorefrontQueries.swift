import Foundation

/// The Storefront GraphQL documents the app sends and the shapes their responses are decoded with.
/// The query and the decoder that reads it live side by side so a field added to one is reviewed
/// against the other.
enum StorefrontQueries {
    /// The product fields every product query asks for. Variants carry their own availability and,
    /// when the store exposes it, the quantity left.
    private static let productFields = """
      id
      handle
      title
      description
      availableForSale
      featuredImage { url }
      priceRange { minVariantPrice { amount currencyCode } }
      collections(first: 1) { nodes { handle } }
      options { name values }
      variants(first: 100) {
        nodes {
          id
          availableForSale
          quantityAvailable
          selectedOptions { name value }
        }
      }
    """

    static let collections = """
    query Collections($first: Int!) {
      collections(first: $first) {
        nodes {
          id
          handle
          title
          description
          image { url }
        }
      }
    }
    """

    static let collectionProducts = """
    query CollectionProducts($handle: String!, $first: Int!, $after: String) {
      collection(handle: $handle) {
        products(first: $first, after: $after) {
          pageInfo { hasNextPage endCursor }
          nodes {
    \(productFields)
          }
        }
      }
    }
    """

    static let products = """
    query Products($first: Int!, $after: String) {
      products(first: $first, after: $after) {
        pageInfo { hasNextPage endCursor }
        nodes {
    \(productFields)
        }
      }
    }
    """

    /// A shopper's search across the whole shop: the words and the parts of the filter the store can
    /// answer, ordered the way they asked for.
    static let searchProducts = """
    query SearchProducts($query: String, $first: Int!, $after: String, $sortKey: ProductSortKeys, $reverse: Boolean) {
      products(first: $first, after: $after, query: $query, sortKey: $sortKey, reverse: $reverse) {
        pageInfo { hasNextPage endCursor }
        nodes {
    \(productFields)
        }
      }
    }
    """

    /// The same search inside one collection, so the collection is a filter the store applies rather
    /// than a narrowing of a page that already came back.
    static let collectionSearchProducts = """
    query CollectionSearchProducts($handle: String!, $query: String, $first: Int!, $after: String, $sortKey: ProductSortKeys, $reverse: Boolean) {
      collection(handle: $handle) {
        products(first: $first, after: $after, query: $query, sortKey: $sortKey, reverse: $reverse) {
          pageInfo { hasNextPage endCursor }
          nodes {
    \(productFields)
          }
        }
      }
    }
    """
}

/// The shape of a collections response.
struct CollectionsResponse: Decodable {
    struct Payload: Decodable {
        let collections: Connection
    }

    struct Connection: Decodable {
        let nodes: [Node]
    }

    struct Node: Decodable {
        struct Image: Decodable {
            let url: String
        }

        let id: String
        let handle: String
        let title: String
        let description: String?
        let image: Image?
    }

    let data: Payload
}

/// The shape of a products page, whether it was asked for across the shop or within one collection.
/// Exactly one of `products` and `collection` is populated, which is what lets one decoder read both
/// queries.
struct ProductPageResponse: Decodable {
    struct Payload: Decodable {
        let products: Connection?
        let collection: CollectionPayload?
    }

    struct CollectionPayload: Decodable {
        let products: Connection
    }

    struct Connection: Decodable {
        let pageInfo: PageInfo
        let nodes: [Node]
    }

    struct PageInfo: Decodable {
        let hasNextPage: Bool
        let endCursor: String?
    }

    struct Node: Decodable {
        struct Image: Decodable {
            let url: String
        }

        struct Money: Decodable {
            let amount: String
            let currencyCode: String
        }

        struct PriceRange: Decodable {
            let minVariantPrice: Money
        }

        struct Option: Decodable {
            let name: String
            let values: [String]
        }

        struct Collections: Decodable {
            struct Item: Decodable {
                let handle: String
            }

            let nodes: [Item]
        }

        struct Variants: Decodable {
            let nodes: [Variant]
        }

        struct Variant: Decodable {
            struct SelectedOption: Decodable {
                let name: String
                let value: String
            }

            let id: String
            let availableForSale: Bool
            let quantityAvailable: Int?
            let selectedOptions: [SelectedOption]
        }

        let id: String
        let handle: String
        let title: String
        let description: String?
        let availableForSale: Bool
        let featuredImage: Image?
        let collections: Collections?
        let priceRange: PriceRange
        let options: [Option]
        let variants: Variants
    }

    let data: Payload
}

extension Product {
    /// Builds a product from a Storefront node. Returns nil when the price is unreadable or the store
    /// answers in a currency the app cannot present, rather than showing a wrong amount.
    init?(storefront node: ProductPageResponse.Node, collection fallback: ProductCollection) {
        let money = node.priceRange.minVariantPrice
        guard
            money.currencyCode == "ZAR",
            let price = Decimal(string: money.amount, locale: Locale(identifier: "en_US_POSIX"))
        else {
            return nil
        }

        let resolvedCollection = node.collections?.nodes.first
            .map { ProductCollection(storefrontHandle: $0.handle) } ?? fallback

        let sizes = node.options
            .first { $0.name.caseInsensitiveCompare("Size") == .orderedSame }?
            .values ?? []

        let variants = node.variants.nodes.map { variant in
            ProductVariant(
                id: variant.id,
                size: variant.selectedOptions
                    .first { $0.name.caseInsensitiveCompare("Size") == .orderedSame }?
                    .value,
                isAvailable: variant.availableForSale,
                quantityAvailable: variant.quantityAvailable
            )
        }

        self.init(
            id: node.id,
            handle: node.handle,
            title: node.title,
            collection: resolvedCollection,
            price: price,
            sizes: sizes,
            isAvailable: node.availableForSale,
            descriptionText: node.description ?? "",
            imageURL: node.featuredImage.flatMap { URL(string: $0.url) },
            variants: variants
        )
    }
}

extension ProductCollection {
    /// Maps a collection handle from the store onto the department the app themes.
    ///
    /// The store's own handles are the source of truth for navigation: Ackermans files products
    /// under women, kids, sale, beauty, teens and so on. This only decides which colour a tile gets,
    /// so an unrecognised department is a neutral tile rather than a wrong one. "women" is checked
    /// before "men" because it contains it.
    init(storefrontHandle handle: String) {
        let normalised = handle.lowercased()
        if normalised.contains("women") {
            self = .womenswear
        } else if normalised.contains("men") {
            self = .menswear
        } else if normalised.contains("kid") || normalised.contains("teen") || normalised.contains("child") {
            self = .kids
        } else if normalised.contains("home") {
            self = .homeware
        } else {
            self = .other
        }
    }
}

