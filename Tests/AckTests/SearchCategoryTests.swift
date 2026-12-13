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
        store.filter.collectionHandle = "men"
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
