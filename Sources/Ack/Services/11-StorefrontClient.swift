import Foundation

enum StorefrontError: Error, Equatable {
    case notConfigured
    case transport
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

    static let empty = ProductPage(products: [], hasNextPage: false, endCursor: nil)
}

/// What the app needs from a storefront. The live Shopify client and the fixture client both
/// implement this, so every screen is built and tested against one contract.
protocol StorefrontClient: Sendable {
    func collections(first: Int) async throws -> [StorefrontCollection]
    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage
    /// Products matching a shopper's search. `text` may be empty: a filter on its own is a search, and
    /// so is an empty query with no filter, which is the whole catalogue.
    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage
}

extension StorefrontClient {
    /// Products in one of the collections the app models.
    func products(in collection: ProductCollection, first: Int = 24, after: String? = nil) async throws -> ProductPage {
        try await products(inCollection: collection.rawValue, first: first, after: after)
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

    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage {
        let collection = handle.map { ProductCollection(storefrontHandle: $0) } ?? .other
        let data: Data
        if let handle {
            data = try await send(
                StorefrontQueries.collectionProducts,
                variables: CollectionProductsVariables(handle: handle, first: first, after: after)
            )
        } else {
            data = try await send(
                StorefrontQueries.products,
                variables: ProductsVariables(first: first, after: after)
            )
        }
        return try Self.decodeProductPage(data, collection: collection)
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let query = filter.storefrontQuery(text: text)
        let sortKey = filter.sort.storefrontSortKey(isSearching: query.isEmpty == false)
        let data: Data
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
        let fallback = filter.collectionHandle.map { ProductCollection(storefrontHandle: $0) } ?? .other
        return try Self.decodeProductPage(data, collection: fallback)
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
            let (data, _) = try await URLSession.shared.data(for: request)
            return data
        } catch {
            throw StorefrontError.transport
        }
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

    /// Decodes a products page. A store that answers with no collection at all is an empty page,
    /// not a failure; a body that cannot be read at all is a decoding error.
    static func decodeProductPage(_ data: Data, collection: ProductCollection) throws -> ProductPage {
        do {
            let response = try JSONDecoder().decode(ProductPageResponse.self, from: data)
            guard let connection = response.data.products ?? response.data.collection?.products else {
                return .empty
            }
            let products = connection.nodes.compactMap { node in
                Product(storefront: node, collection: collection)
            }
            return ProductPage(
                products: products,
                hasNextPage: connection.pageInfo.hasNextPage,
                endCursor: connection.pageInfo.endCursor
            )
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
}

private struct ProductsVariables: Encodable {
    let first: Int
    let after: String?
}

/// The variables of a search. `query` is nil rather than empty when nothing narrows the search, which
/// is how the store is told to return the whole catalogue instead of matching the empty string.
private struct SearchProductsVariables: Encodable {
    let query: String?
    let first: Int
    let after: String?
    let sortKey: String?
    let reverse: Bool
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

