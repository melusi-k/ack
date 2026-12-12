import Foundation
import Testing
@testable import Ack

/// A storefront that answers a search with one fixed page, so the search screen's states are tested
/// without a network.
private struct StubSearchClient: StorefrontClient {
    var page: ProductPage

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage { .empty }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        page
    }
}

/// Records what a search was asked for, so a test can fail when the store is never asked.
private final class SearchRecorder: @unchecked Sendable {
    var text: String?
    var filter: ProductFilter?
}

/// A storefront that answers with a fixed page and records the question it was asked.
private struct RecordingSearchClient: StorefrontClient {
    let recorder: SearchRecorder
    var page: ProductPage

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage { .empty }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        recorder.text = text
        recorder.filter = filter
        return page
    }
}

/// A storefront whose search cannot reach the shop at all.
private struct FailingSearchClient: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] { throw StorefrontError.transport }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }
}

@MainActor
struct SearchLoadingTests {
    /// If the store call is stubbed out or bypassed, the recorder stays empty and this fails: the
    /// search has to be the store's answer, asked with the shopper's words and filter.
    @Test func theSearchAsksTheStoreWithTheWordsAndTheFilter() async {
        let recorder = SearchRecorder()
        let store = ShopStore(client: RecordingSearchClient(recorder: recorder, page: .empty))
        store.searchText = "denim"
        store.filter.inStockOnly = true
        store.filter.priceRange = PriceRange(minimum: 100, maximum: 300)
        store.filter.collectionHandle = "menswear"

        await store.search()

        #expect(recorder.text == "denim")
        #expect(recorder.filter == store.filter)
        #expect(recorder.filter?.inStockOnly == true)
        #expect(recorder.filter?.priceRange == PriceRange(minimum: 100, maximum: 300))
        #expect(recorder.filter?.collectionHandle == "menswear")
        #expect(store.searchState == .results)
    }

    /// An empty box with no filter is not a search, so nothing is asked and the screen stays on its
    /// prompt rather than showing an empty catalogue as a result.
    @Test func anEmptySearchDoesNotAskTheStore() async {
        let recorder = SearchRecorder()
        let store = ShopStore(client: RecordingSearchClient(recorder: recorder, page: .empty))

        await store.search()

        #expect(recorder.text == nil)
        #expect(store.searchState == .idle)
        #expect(store.searchResults.isEmpty)
    }

    /// A filter on its own is a search: the box is empty but the shopper asked for something.
    @Test func aFilterWithoutWordsStillAsksTheStore() async {
        let recorder = SearchRecorder()
        let store = ShopStore(client: RecordingSearchClient(recorder: recorder, page: .empty))
        store.filter.inStockOnly = true

        await store.search()

        #expect(recorder.text == "")
        #expect(recorder.filter?.inStockOnly == true)
    }

    @Test func aSearchAgainstTheFixtureReturnsMatchingProducts() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        store.searchText = "dress"

        await store.search()

        #expect(store.searchState == .results)
        #expect(store.searchResults.isEmpty == false)
        #expect(store.searchResults.allSatisfy { $0.title.localizedCaseInsensitiveContains("dress") })
    }

    @Test func aSearchThatFindsNothingIsAnHonestEmptyResult() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        store.searchText = "nothing in this shop"

        await store.search()

        #expect(store.searchState == .results)
        #expect(store.searchResults.isEmpty)
    }

    @Test func aFailedSearchSaysWhyAndKeepsNothing() async {
        let store = ShopStore(client: FailingSearchClient())
        // A search has to be a search: an empty box with no filter sends no request, so the failure
        // path needs words to fail on.
        store.searchText = "denim"

        await store.search()

        guard case .failed(let message) = store.searchState else {
            Issue.record("Expected a failed search state, got \(store.searchState)")
            return
        }
        #expect(message.contains("could not be reached"))
        #expect(store.searchResults.isEmpty)
    }

    @Test func theSizeFilterDropsResultsTheStoreCouldNotAnswerFor() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        store.filter.sizes = ["S"]

        await store.search()

        #expect(store.searchState == .results)
        #expect(store.searchResults.isEmpty == false)
        #expect(store.searchResults.allSatisfy { $0.hasStock(in: ["S"]) })
    }

    @Test func clearingTheFiltersLeavesTheScreenIdleWhenNothingIsTyped() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        store.filter.inStockOnly = true
        store.filter.priceRange = PriceRange(minimum: 0, maximum: 10)
        await store.search()
        #expect(store.searchResults.isEmpty)

        await store.clearFilters()

        // With no words and no filter left there is nothing to search for, so the screen goes back to
        // its idle state instead of asking the store for the whole catalogue.
        #expect(store.filter.isClear)
        #expect(store.searchState == .idle)
        #expect(store.searchResults.isEmpty)
    }

    @Test func clearingTheFiltersRunsTheSearchAgainWhenThereAreWords() async {
        let recorder = SearchRecorder()
        let store = ShopStore(client: RecordingSearchClient(recorder: recorder, page: .empty))
        store.searchText = "denim"
        store.filter.inStockOnly = true
        await store.search()
        #expect(recorder.filter?.inStockOnly == true)

        await store.clearFilters()

        #expect(store.filter.isClear)
        #expect(recorder.filter?.inStockOnly == false)
        #expect(recorder.text == "denim")
    }

    @Test func theChosenOrderSurvivesANewSearch() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        store.filter.sort = .priceLowToHigh

        await store.search()
        let firstRunPrices = store.searchResults.map(\.price)

        store.searchText = "shirt"
        await store.search()

        #expect(store.filter.sort == .priceLowToHigh)
        #expect(firstRunPrices == firstRunPrices.sorted())
        #expect(store.searchResults.map(\.price) == store.searchResults.map(\.price).sorted())
    }

    @Test func choosingACollectionRunsTheSearchWithIt() async {
        let store = ShopStore(client: FixtureStorefrontClient())

        await store.selectSearchCollection("menswear")

        #expect(store.filter.collectionHandle == "menswear")
        #expect(store.searchResults.isEmpty == false)
        #expect(store.searchResults.allSatisfy { $0.collection == .menswear })
    }

    @Test func aPageFromTheStoreIsNarrowedBeforeItIsShown() async {
        let soldOut = Product(
            id: "sold-out",
            handle: "sold-out",
            title: "Sold out dress",
            collection: .womenswear,
            price: 199.99,
            isAvailable: false,
            variants: [ProductVariant(id: "sold-out-1", size: "S", isAvailable: false, quantityAvailable: 0)]
        )
        let inStock = Product(
            id: "in-stock",
            handle: "in-stock",
            title: "In stock dress",
            collection: .womenswear,
            price: 299.99,
            variants: [ProductVariant(id: "in-stock-1", size: "S", isAvailable: true, quantityAvailable: 2)]
        )
        let page = ProductPage(products: [soldOut, inStock], hasNextPage: false, endCursor: nil)
        let store = ShopStore(client: StubSearchClient(page: page))
        store.filter.inStockOnly = true

        await store.search()

        #expect(store.searchResults.map(\.id) == ["in-stock"])
    }
}
