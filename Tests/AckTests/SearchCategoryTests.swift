import Foundation
import Testing
@testable import Ack

/// The category the filter sheet now offers: a search narrowed to one of the site's departments
/// returns only that department's products, and clearing it brings the rest back. The collection is
/// the store's own handle, the same one the shop's pills open, so a category means one thing.
@MainActor
struct SearchCategoryTests {
    private var dress: Product {
        Product(
            id: "1",
            handle: "wrap-dress",
            title: "Wrap dress",
            collection: .womenswear,
            collectionHandles: ["women", "women-clothing"],
            price: 349.99,
            sizes: ["S", "M"]
        )
    }

    private var tee: Product {
        Product(
            id: "2",
            handle: "cotton-tee",
            title: "Cotton crew tee",
            collection: .menswear,
            collectionHandles: ["mens", "mens-clothing"],
            price: 129.99,
            sizes: ["S", "M"]
        )
    }

    private func shop() -> ShopStore {
        ShopStore(client: FixtureStorefrontClient(catalogue: [dress, tee]))
    }

    @Test func aCategoryOnItsOwnNarrowsTheSearch() async {
        let store = shop()
        store.filter.collectionHandle = "women"

        await store.search()

        #expect(store.searchResults.map(\.id) == ["1"])
        #expect(store.filter.activeCount == 1)
    }

    @Test func aCategoryNarrowsTheWordsTheShopperTyped() async {
        let store = shop()
        store.searchText = "shirt"
        store.filter.collectionHandle = "mens"

        await store.search()

        // Neither product is called a shirt, so the honest answer is that nothing matches both.
        #expect(store.searchResults.isEmpty)

        store.searchText = "dress"
        await store.search()

        #expect(store.searchResults.isEmpty)
    }

    @Test func clearingTheCategoryBringsTheOtherProductsBack() async {
        let store = shop()
        store.filter.collectionHandle = "mens"
        await store.search()
        #expect(store.searchResults.map(\.id) == ["2"])

        await store.clearFilters()

        // Nothing is narrowing the search and there are no words, so there is nothing to ask for.
        #expect(store.searchState == .idle)
        #expect(store.filter.isClear)
    }

    @Test func choosingACategoryRunsTheSearchItNarrows() async {
        let store = shop()

        await store.selectSearchCollection("women")

        #expect(store.filter.collectionHandle == "women")
        #expect(store.searchResults.map(\.id) == ["1"])

        await store.selectSearchCollection(nil)

        #expect(store.filter.collectionHandle == nil)
    }
}

/// A store that answers a collection's products and ignores the words, the way the shop's collection
/// connection does: it takes no query at all. The app has to match the words on what comes back.
private struct CollectionThatCannotSearch: StorefrontClient {
    let catalogue: [Product]
    var pageSize: Int = 24

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        page(catalogue.filter { $0.collectionHandles.contains(handle ?? "") }, after: after)
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        // Deliberately ignores `text`: this connection cannot carry it. It does page, because a
        // shopper scrolling further is a different request from the one before it.
        page(
            catalogue.filter { product in
                guard let handle = filter.collectionHandle else { return true }
                return product.collectionHandles.contains(handle)
            },
            after: after
        )
    }

    func products(ids: [String]) async throws -> [Product] { catalogue.filter { ids.contains($0.id) } }

    private func page(_ matching: [Product], after: String?) -> ProductPage {
        let start = after.flatMap(Int.init) ?? 0
        guard start < matching.count else { return .empty }
        let limit = min(pageSize, matching.count - start)
        let slice = Array(matching[start..<(start + limit)])
        let next = start + limit
        return ProductPage(
            products: slice,
            hasNextPage: next < matching.count,
            endCursor: next < matching.count ? String(next) : nil
        )
    }
}

extension SearchCategoryTests {
    /// The collection connection takes no query, so the words are matched here. That means reading
    /// past the first page: the product the shopper is looking for can be further in.
    @Test func wordsAreMatchedHereWhenTheShopCannotAnswerThem() async {
        var catalogue: [Product] = (0..<50).map { index in
            Product(
                id: "filler-\(index)",
                handle: "filler-\(index)",
                title: "Plain tee \(index)",
                collection: .womenswear,
                collectionHandles: ["women"],
                price: 99.99,
                sizes: ["M"]
            )
        }
        catalogue.append(dress)

        let store = ShopStore(client: CollectionThatCannotSearch(catalogue: catalogue))
        store.searchText = "dress"
        store.filter.collectionHandle = "women"

        await store.search()

        #expect(store.searchResults.map(\.title) == ["Wrap dress"])
    }

    /// The document the app sends for a search inside a collection must not ask for a query: the shop
    /// refuses the whole request when it does.
    @Test func theCollectionSearchDocumentAsksForNoQuery() {
        #expect(StorefrontQueries.collectionSearchProducts.contains("query:") == false)
        #expect(StorefrontQueries.collectionSearchProducts.contains("$query") == false)
    }
}
