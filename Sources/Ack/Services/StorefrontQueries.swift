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
      descriptionHtml
      availableForSale
      featuredImage { url }
      images(first: 8) { nodes { url } }
      priceRange { minVariantPrice { amount currencyCode } }
      collections(first: 10) { nodes { handle } }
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

    /// Products by id, for a bag whose lines were saved in an earlier launch: one call answers the
    /// whole bag. The store answers one entry per id in the order asked, and an id it no longer has
    /// comes back as null rather than failing the call, which is how the bag can say what happened to
    /// a line instead of losing it.
    static let productsByID = """
    query ProductsByID($ids: [ID!]!) {
      nodes(ids: $ids) {
        ... on Product {
          \(productFields)
        }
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
    query CollectionProducts($handle: String!, $first: Int!, $after: String, $filters: [ProductFilter!]) {
      collection(handle: $handle) {
        products(first: $first, after: $after, filters: $filters) {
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

    /// A shopper's search across the whole shop: their words plus the parts of the filter the store
    /// can answer itself, in the order they asked for.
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

    /// The shopper's search with a filter the store applies itself. The `search` query is the product
    /// connection that takes `productFilters`, which is where a size can be answered by the shop
    /// instead of checked here. `types: [PRODUCT]` keeps pages and articles out of a product search.
    static let filteredSearchProducts = """
    query FilteredSearchProducts($query: String!, $first: Int!, $after: String, $sortKey: SearchSortKeys, $reverse: Boolean, $productFilters: [ProductFilter!]) {
      search(query: $query, first: $first, after: $after, types: [PRODUCT], sortKey: $sortKey, reverse: $reverse, productFilters: $productFilters) {
        pageInfo { hasNextPage endCursor }
        nodes {
          ... on Product {
    \(productFields)
          }
        }
      }
    }
    """

    /// The same search inside one collection, so the collection is a filter the store applies rather
    /// than a narrowing of a page that already came back.
    /// A search inside one collection. The collection's products connection takes no `query`: the
    /// shop refuses a request that asks for one, so the words are matched on the products that come
    /// back rather than sent. See `ProductFilter.answersWordsAtStore(text:)`.
    static let collectionSearchProducts = """
    query CollectionSearchProducts($handle: String!, $first: Int!, $after: String, $sortKey: ProductCollectionSortKeys, $reverse: Boolean) {
      collection(handle: $handle) {
        products(first: $first, after: $after, sortKey: $sortKey, reverse: $reverse) {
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
        /// The shop's own search, used when it answers a filter itself. Its nodes are search results,
        /// and the query asks only for the products among them.
        let search: Connection?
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

        struct Images: Decodable {
            struct Item: Decodable {
                let url: String
            }

            let nodes: [Item]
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
        let descriptionHtml: String?
        let availableForSale: Bool
        let featuredImage: Image?
        let images: Images?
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
    ///
    /// `collectionHandle` is the handle that was asked for, if any. It is added to the product's own
    /// handles when the store did not list it, because a product that came back from a collection
    /// query is in that collection.
    init?(storefront node: ProductPageResponse.Node, collectionHandle queriedHandle: String?) {
        let money = node.priceRange.minVariantPrice
        guard
            money.currencyCode == "ZAR",
            let price = Decimal(string: money.amount, locale: Locale(identifier: "en_US_POSIX"))
        else {
            return nil
        }

        var handles = node.collections?.nodes.map(\.handle) ?? []
        if let queriedHandle, handles.contains(queriedHandle) == false {
            handles.append(queriedHandle)
        }

        // The department is only a colour; the store's own handles above decide what it belongs to.
        let resolvedCollection = handles.first
            .map { ProductCollection(storefrontHandle: $0) } ?? .other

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
            collectionHandles: handles,
            price: price,
            sizes: sizes,
            isAvailable: node.availableForSale,
            descriptionText: node.description ?? "",
            descriptionHTML: node.descriptionHtml,
            imageURL: node.featuredImage.flatMap { URL(string: $0.url) },
            imageURLs: node.images?.nodes.compactMap { URL(string: $0.url) },
            variants: variants
        )
    }
}

extension ProductCollection {
    /// Maps a collection handle from the store onto the department the app themes.
    ///
    /// This decides a tile colour and nothing else. The store's own handle stays the product's
    /// identity (`Product.collectionHandles`), so a collection the app has never heard of still
    /// lists its products. "women" is checked before "men" because it contains it.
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

/// The shape of a products-by-id answer. `nodes` holds one entry per id asked for, null where the
/// shop has nothing for that id.
struct ProductsByIDResponse: Decodable {
    struct Payload: Decodable {
        let nodes: [ProductPageResponse.Node?]
    }

    let data: Payload
}
