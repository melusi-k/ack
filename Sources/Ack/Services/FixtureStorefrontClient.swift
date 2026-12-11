import Foundation

/// A storefront that answers from a fixed catalogue instead of the network.
///
/// The app uses it until a shop domain and Storefront token are configured, so every screen is
/// built against the same protocol the live shop implements. Screens that show its data label it as
/// sample data; nothing here is presented as live stock or a live price.
struct FixtureStorefrontClient: StorefrontClient {
    var catalogue: [Product]
    var availableCollections: [StorefrontCollection]
    var pageSize: Int

    init(
        catalogue: [Product] = Product.fixtureCatalogue,
        collections: [StorefrontCollection] = StorefrontCollection.builtIn,
        pageSize: Int = 6
    ) {
        self.catalogue = catalogue
        self.availableCollections = collections
        self.pageSize = pageSize
    }

    func collections(first: Int = 20) async throws -> [StorefrontCollection] {
        Array(availableCollections.prefix(max(first, 0)))
    }

    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage {
        let matching: [Product]
        if let handle {
            matching = catalogue.filter { $0.collection.rawValue == handle }
        } else {
            matching = catalogue
        }
        return page(from: matching, first: first, after: after)
    }

    func products(matching query: String, first: Int, after: String?) async throws -> ProductPage {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return page(from: catalogue, first: first, after: after) }
        let matching = catalogue.filter { product in
            product.title.localizedCaseInsensitiveContains(trimmed)
                || product.descriptionText.localizedCaseInsensitiveContains(trimmed)
                || product.collection.title.localizedCaseInsensitiveContains(trimmed)
        }
        return page(from: matching, first: first, after: after)
    }

    /// The fixture's cursor is the offset of the next product, which is enough to exercise paging
    /// without pretending to be Shopify's opaque cursor.
    private func page(from products: [Product], first: Int, after: String?) -> ProductPage {
        let start = after.flatMap(Int.init) ?? 0
        guard start >= 0, start < products.count, first > 0 else { return .empty }

        let limit = min(min(first, pageSize), products.count - start)
        let slice = Array(products[start..<(start + limit)])
        let next = start + limit
        let hasNextPage = next < products.count
        return ProductPage(products: slice, hasNextPage: hasNextPage, endCursor: hasNextPage ? String(next) : nil)
    }
}
