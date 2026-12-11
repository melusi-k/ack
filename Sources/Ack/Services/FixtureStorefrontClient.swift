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
            matching = catalogue.filter { $0.collectionHandles.contains(handle) }
        } else {
            matching = catalogue
        }

        let start = after.flatMap(Int.init) ?? 0
        guard start >= 0, start < matching.count, first > 0 else { return .empty }

        let limit = min(min(first, pageSize), matching.count - start)
        let page = Array(matching[start..<(start + limit)])
        let next = start + limit
        let hasNextPage = next < matching.count
        return ProductPage(products: page, hasNextPage: hasNextPage, endCursor: hasNextPage ? String(next) : nil)
    }
}
