import Foundation

enum StorefrontError: Error, Equatable {
    case notConfigured
    case transport
    case decoding
}

/// The shop domain and public Storefront access token. Neither belongs in the repository;
/// they arrive through the generated Info.plist once the store is connected.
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

protocol StorefrontClient: Sendable {
    func products(in collection: ProductCollection, first: Int) async throws -> [Product]
}

/// Reads products from the Shopify Storefront GraphQL API.
struct ShopifyStorefrontClient: StorefrontClient {
    /// The Storefront API version this client is written against.
    static let apiVersion = "2026-07"

    let configuration: StorefrontConfiguration?

    init(configuration: StorefrontConfiguration? = StorefrontConfiguration.load()) {
        self.configuration = configuration
    }

    func products(in collection: ProductCollection, first: Int = 24) async throws -> [Product] {
        guard let configuration else { throw StorefrontError.notConfigured }
        guard let url = URL(string: "https://\(configuration.shopDomain)/api/\(Self.apiVersion)/graphql.json") else {
            throw StorefrontError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.accessToken, forHTTPHeaderField: "X-Shopify-Storefront-Access-Token")
        request.httpBody = try JSONEncoder().encode(
            GraphQLRequest(
                query: Self.collectionProductsQuery,
                variables: .init(handle: collection.rawValue, first: first)
            )
        )

        let data: Data
        do {
            (data, _) = try await URLSession.shared.data(for: request)
        } catch {
            throw StorefrontError.transport
        }

        return try Self.decodeProducts(data, collection: collection)
    }

    static let collectionProductsQuery = """
    query CollectionProducts($handle: String!, $first: Int!) {
      collection(handle: $handle) {
        products(first: $first) {
          nodes {
            id
            handle
            title
            availableForSale
            priceRange {
              minVariantPrice {
                amount
                currencyCode
              }
            }
            options {
              name
              values
            }
          }
        }
      }
    }
    """

    /// Decodes a Storefront response body into products. Kept separate from the request so the
    /// payload contract is tested without a network.
    static func decodeProducts(_ data: Data, collection: ProductCollection) throws -> [Product] {
        do {
            let response = try JSONDecoder().decode(ProductsResponse.self, from: data)
            return response.data.collection?.products.nodes.compactMap {
                Product(shopify: $0, collection: collection)
            } ?? []
        } catch {
            throw StorefrontError.decoding
        }
    }
}

private struct GraphQLRequest: Encodable {
    struct Variables: Encodable {
        let handle: String
        let first: Int
    }

    let query: String
    let variables: Variables
}

struct ProductsResponse: Decodable {
    struct Payload: Decodable {
        let collection: CollectionPayload?
    }

    struct CollectionPayload: Decodable {
        let products: Products
    }

    struct Products: Decodable {
        let nodes: [Node]
    }

    struct Node: Decodable {
        struct PriceRange: Decodable {
            struct Amount: Decodable {
                let amount: String
                let currencyCode: String
            }

            let minVariantPrice: Amount
        }

        struct Option: Decodable {
            let name: String
            let values: [String]
        }

        let id: String
        let handle: String
        let title: String
        let availableForSale: Bool
        let priceRange: PriceRange
        let options: [Option]
    }

    let data: Payload
}

extension Product {
    /// Builds a product from a Storefront node. Returns nil when the price is unreadable or the
    /// store answers in a currency the app cannot present, rather than showing a wrong amount.
    init?(shopify node: ProductsResponse.Node, collection: ProductCollection) {
        let amount = node.priceRange.minVariantPrice
        guard
            amount.currencyCode == "ZAR",
            let price = Decimal(string: amount.amount, locale: Locale(identifier: "en_US_POSIX"))
        else {
            return nil
        }

        let sizes = node.options.first { $0.name.caseInsensitiveCompare("Size") == .orderedSame }?.values ?? []
        self.init(
            id: node.id,
            handle: node.handle,
            title: node.title,
            collection: collection,
            price: price,
            sizes: sizes,
            isAvailable: node.availableForSale
        )
    }
}
