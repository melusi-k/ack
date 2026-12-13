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

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        var matching: [Product]
        if let handle {
            matching = catalogue.filter { $0.collectionHandles.contains(handle) }
        } else {
            matching = catalogue
        }
        // The sample catalogue is small enough to answer the filter here, the way the store answers it
        // for a collection.
        matching = matching.filter { filter.matches($0) }

        return page(of: matching, first: first, after: after)
    }

    /// The same search contract the live client answers: the filter, the words and the order, applied
    /// to the fixed catalogue instead of the network.
    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = catalogue
            .filter { filter.matches($0) }
            .filter { words.isEmpty || $0.title.localizedCaseInsensitiveContains(words) }
            .ordered(by: filter.sort)
        return page(of: matching, first: first, after: after)
    }

    /// The fixture catalogue answers by id the way the store does: what it has, and nothing for an
    /// id it does not know.
    func products(ids: [String]) async throws -> [Product] {
        let wanted = Set(ids)
        return catalogue.filter { wanted.contains($0.id) }
    }

    /// One page of a list, in the shape the live store answers with: the products, whether there is
    /// another page, and a cursor that is the index of the next one.
    private func page(of matching: [Product], first: Int, after: String?) -> ProductPage {
        let start = after.flatMap(Int.init) ?? 0
        guard start >= 0, start < matching.count, first > 0 else { return .empty }

        let limit = min(min(first, pageSize), matching.count - start)
        let slice = Array(matching[start..<(start + limit)])
        let next = start + limit
        let hasNextPage = next < matching.count
        return ProductPage(products: slice, hasNextPage: hasNextPage, endCursor: hasNextPage ? String(next) : nil)
    }
}
