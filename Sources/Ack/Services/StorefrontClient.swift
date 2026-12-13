import Foundation

enum StorefrontError: Error, Equatable {
    case notConfigured
    case transport
    /// The store answered, but with a GraphQL error rather than data.
    case graphQL(String)
    case decoding
}

/// The shop domain and public Storefront access token. Neither belongs in the repository; they
/// arrive through the generated Info.plist once the store is connected.
struct StorefrontConfiguration: Sendable, Equatable {
    let shopDomain: String
    let accessToken: String

    static func load(from bundle: Bundle = .main) -> StorefrontConfiguration? {
        guard
            let domain = bundle.object(forInfoDictionaryKey: "ShopifyShopDomain") as? String,
            let token = bundle.object(forInfoDictionaryKey: "ShopifyStorefrontToken") as? String,
            !domain.isEmpty,
            !token.isEmpty
        else {
            return nil
        }
        return StorefrontConfiguration(shopDomain: domain, accessToken: token)
    }
}

/// One page of products and the cursor needed to ask for the next one.
struct ProductPage: Sendable, Equatable {
    let products: [Product]
    let hasNextPage: Bool
    let endCursor: String?
    /// True when the store answered with no such collection. A collection that does not exist for
    /// this channel is not the same thing as a collection that exists and holds nothing, and the
    /// shop says so rather than showing an empty shelf.
    let collectionMissing: Bool

    init(products: [Product], hasNextPage: Bool, endCursor: String?, collectionMissing: Bool = false) {
        self.products = products
        self.hasNextPage = hasNextPage
        self.endCursor = endCursor
        self.collectionMissing = collectionMissing
    }

    static let empty = ProductPage(products: [], hasNextPage: false, endCursor: nil)

    static func missing(collection handle: String) -> ProductPage {
        ProductPage(products: [], hasNextPage: false, endCursor: nil, collectionMissing: true)
    }
}

/// What the app needs from a storefront. The live Shopify client and the fixture client both
/// implement this, so every screen is built and tested against one contract.
protocol StorefrontClient: Sendable {
    func collections(first: Int) async throws -> [StorefrontCollection]
    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage
    /// Products matching a shopper's search. The words may be empty: a filter on its own is a search,
    /// and the store answers it with everything the filter allows.
    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage
    /// The products behind a set of ids, in one call. An id the shop no longer has is simply absent
    /// from the answer, so a caller can tell "gone" from "could not ask".
    func products(ids: [String]) async throws -> [Product]
}

extension StorefrontClient {
    /// A store that cannot answer by id says so, rather than answering with nothing. Nothing would
    /// read as "the shop no longer has any of these", which is the one wrong answer here.
    func products(ids: [String]) async throws -> [Product] {
        throw StorefrontError.notConfigured
    }

    /// Products in one of the collections the app models.
    func products(in collection: ProductCollection, filter: ProductFilter = ProductFilter(), first: Int = 24, after: String? = nil) async throws -> ProductPage {
        try await products(inCollection: collection.rawValue, filter: filter, first: first, after: after)
    }
}

/// Reads the live shop through the Shopify Storefront GraphQL API.
struct ShopifyStorefrontClient: StorefrontClient {
    /// The Storefront API version this client is written against.
    static let apiVersion = "2026-07"

    let configuration: StorefrontConfiguration?

    init(configuration: StorefrontConfiguration? = StorefrontConfiguration.load()) {
        self.configuration = configuration
    }

    func collections(first: Int = 20) async throws -> [StorefrontCollection] {
        let data = try await send(StorefrontQueries.collections, variables: CollectionsVariables(first: first))
        return try Self.decodeCollections(data)
    }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let data: Data
        if let handle {
            let filters = filter.collectionProductFilters()
            data = try await send(
                StorefrontQueries.collectionProducts,
                variables: CollectionProductsVariables(
                    handle: handle,
                    first: first,
                    after: after,
                    filters: filters.isEmpty ? nil : filters
                )
            )
        } else {
            data = try await send(
                StorefrontQueries.products,
                variables: ProductsVariables(first: first, after: after)
            )
        }
        return try Self.decodeProductPage(data, queriedHandle: handle)
    }

    /// The shopper's search, as a store query rather than a filter on a page that already came back.
    /// The words, the price range and the availability go to the store as search terms and the order
    /// goes as a sort key, so the store answers with the products that match, in the order asked for.
    ///
    /// A single size goes to the shop as a variant option filter, so the shop answers the size and the
    /// results are every product it has in that size rather than the ones a page happened to hold.
    ///
    /// Every shop-wide search with words goes to the shop's search connection, with or without a size,
    /// so the same words mean the same thing whether a filter is on or not. The products connection is
    /// left for a search with no words at all, which the search query cannot take.
    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let query = filter.storefrontQuery(text: text)
        let sortKey = filter.sort.storefrontSortKey(isSearching: query.isEmpty == false)
        let data: Data
        if filter.usesShopSearch(text: text) {
            let productFilters = filter.storefrontProductFilters()
            data = try await send(
                StorefrontQueries.filteredSearchProducts,
                variables: FilteredSearchVariables(
                    query: query,
                    first: first,
                    after: after,
                    sortKey: sortKey,
                    reverse: filter.sort.isDescending,
                    productFilters: productFilters.isEmpty ? nil : productFilters
                )
            )
            return try Self.decodeProductPage(data, queriedHandle: nil)
        }
        if let handle = filter.collectionHandle {
            data = try await send(
                StorefrontQueries.collectionSearchProducts,
                variables: CollectionSearchVariables(
                    handle: handle,
                    query: query.isEmpty ? nil : query,
                    first: first,
                    after: after,
                    sortKey: sortKey,
                    reverse: filter.sort.isDescending
                )
            )
        } else {
            data = try await send(
                StorefrontQueries.searchProducts,
                variables: SearchProductsVariables(
                    query: query.isEmpty ? nil : query,
                    first: first,
                    after: after,
                    sortKey: sortKey,
                    reverse: filter.sort.isDescending
                )
            )
        }
        return try Self.decodeProductPage(data, queriedHandle: filter.collectionHandle)
    }

    /// The bag's lines, asked for by id. One call for the whole bag, because a shopper who left three
    /// lines overnight should not wait for three round trips to find out what they cost now.
    func products(ids: [String]) async throws -> [Product] {
        guard ids.isEmpty == false else { return [] }
        let data = try await send(
            StorefrontQueries.productsByID,
            variables: ProductsByIDVariables(ids: ids)
        )
        return try Self.decodeProductsByID(data)
    }

    /// Decodes a products-by-id body. A null entry is a product the shop no longer has, which is an
    /// answer rather than a failure; a body that cannot be read at all is a decoding error.
    static func decodeProductsByID(_ data: Data) throws -> [Product] {
        do {
            let response = try JSONDecoder().decode(ProductsByIDResponse.self, from: data)
            return response.data.nodes.compactMap { node in
                node.flatMap { Product(storefront: $0, collectionHandle: nil) }
            }
        } catch {
            throw StorefrontError.decoding
        }
    }

    private func send<Variables: Encodable>(_ query: String, variables: Variables) async throws -> Data {
        guard let configuration else { throw StorefrontError.notConfigured }
        guard let url = URL(string: "https://\(configuration.shopDomain)/api/\(Self.apiVersion)/graphql.json") else {
            throw StorefrontError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.accessToken, forHTTPHeaderField: "X-Shopify-Storefront-Access-Token")
        guard let body = try? JSONEncoder().encode(GraphQLBody(query: query, variables: variables)) else {
            throw StorefrontError.decoding
        }
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                throw StorefrontError.graphQL("The store answered HTTP \(http.statusCode).")
            }
            if let failure = Self.graphQLErrorMessage(in: data) {
                throw StorefrontError.graphQL(failure)
            }
            return data
        } catch is CancellationError {
            // The caller went away: a row scrolled out of the lazy stack, a search replaced by a
            // newer one. That is not the shop refusing, and reporting it as a transport failure
            // tells the shopper something untrue about the store.
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as StorefrontError {
            throw error
        } catch {
            throw StorefrontError.transport
        }
    }

    /// The first message in a GraphQL `errors` array, if the body carries one. The store answers 200
    /// with an errors array for a bad query, a throttled call or a field this API version does not
    /// have, and reading that body as if it were products is how an empty grid hides a failure.
    static func graphQLErrorMessage(in data: Data) -> String? {
        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let errors = object["errors"] as? [[String: Any]],
            let first = errors.first,
            let message = first["message"] as? String
        else {
            return nil
        }
        return message
    }

    /// Decodes a collections response body. Kept separate from the request so the payload contract
    /// is tested without a network.
    static func decodeCollections(_ data: Data) throws -> [StorefrontCollection] {
        do {
            let response = try JSONDecoder().decode(CollectionsResponse.self, from: data)
            return response.data.collections.nodes.map { node in
                StorefrontCollection(
                    id: node.id,
                    handle: node.handle,
                    title: node.title,
                    descriptionText: node.description ?? "",
                    imageURL: node.image.flatMap { URL(string: $0.url) }
                )
            }
        } catch {
            throw StorefrontError.decoding
        }
    }

    /// Decodes a products page. A collection the store does not return is reported as missing rather
    /// than as an empty collection; a body that cannot be read at all is a decoding error.
    static func decodeProductPage(_ data: Data, queriedHandle: String?) throws -> ProductPage {
        do {
            let response = try JSONDecoder().decode(ProductPageResponse.self, from: data)
            guard
                let connection = response.data.products
                    ?? response.data.collection?.products
                    ?? response.data.search
            else {
                return queriedHandle.map { ProductPage.missing(collection: $0) } ?? .empty
            }
            // A product the app cannot turn into a model is dropped, not fatal: a product priced in
            // a currency this shop does not trade in is skipped on purpose, and one unsupported
            // product should not take the page with it. A body that cannot be read at all is a
            // decoding error, and the shop reports it as a failure rather than an empty shelf.
            let products = connection.nodes.compactMap { node in
                Product(storefront: node, collectionHandle: queriedHandle)
            }
            return ProductPage(
                products: products,
                hasNextPage: connection.pageInfo.hasNextPage,
                endCursor: connection.pageInfo.endCursor
            )
        } catch let error as StorefrontError {
            throw error
        } catch {
            throw StorefrontError.decoding
        }
    }
}

private struct GraphQLBody<Variables: Encodable>: Encodable {
    let query: String
    let variables: Variables
}

private struct CollectionsVariables: Encodable {
    let first: Int
}

private struct CollectionProductsVariables: Encodable {
    let handle: String
    let first: Int
    let after: String?
    let filters: [StorefrontProductFilter]?
}

private struct ProductsVariables: Encodable {
    let first: Int
    let after: String?
}

private struct ProductsByIDVariables: Encodable {
    let ids: [String]
}

/// The variables of a search. `query` is nil rather than empty when nothing narrows the search, which
/// is how the store is told to return everything the filter allows instead of matching nothing.
private struct SearchProductsVariables: Encodable {
    let query: String?
    let first: Int
    let after: String?
    let sortKey: String?
    let reverse: Bool
}

/// The variables of a search the shop filters itself.
private struct FilteredSearchVariables: Encodable {
    let query: String
    let first: Int
    let after: String?
    let sortKey: String?
    let reverse: Bool
    let productFilters: [StorefrontProductFilter]?
}

/// The variables of a search inside one collection.
private struct CollectionSearchVariables: Encodable {
    let handle: String
    let query: String?
    let first: Int
    let after: String?
    let sortKey: String?
    let reverse: Bool
}
