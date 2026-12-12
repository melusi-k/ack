import Foundation
import Testing
@testable import Ack

/// A storefront whose search answers from a list of pages, so a test can put a matching product on a
/// later page than the first and see whether the search finds it.
private struct PagedSearchClient: StorefrontClient, @unchecked Sendable {
    /// One entry per page, in order.
    var pages: [[Product]]
    /// True when the last page still claims another one, so the search keeps asking.
    var endless: Bool = false
    let recorder = PageRecorder()

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage { .empty }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let index = recorder.next()
        let products = index < pages.count ? pages[index] : []
        let hasNext = endless || index + 1 < pages.count
        return ProductPage(products: products, hasNextPage: hasNext, endCursor: hasNext ? "cursor-\(index)" : nil)
    }
}

/// Counts the pages a search asked for.
private final class PageRecorder: @unchecked Sendable {
    private var count = 0
    private let lock = NSLock()

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        let current = count
        count += 1
        return current
    }

    var pagesAskedFor: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }
}

@MainActor
struct SizeFilterPagingTests {
    /// Two sizes cannot be asked for in one store query, so they are checked on the products that
    /// come back. A product whose size is in stock on a later page must be found rather than missed.
    @Test func aSizeMatchOnALaterPageIsFound() async {
        let matching = product(id: "later", size: "8", inStock: true)
        let client = PagedSearchClient(pages: [
            [product(id: "first", size: "8", inStock: false)],
            [matching]
        ])
        let store = ShopStore(client: client)
        store.searchText = "jeans"
        store.filter.toggleSize("8")
        store.filter.toggleSize("10")

        await store.search()

        #expect(store.searchResults.map(\.id) == ["later"])
        #expect(store.searchedWholeResultSet, "the search reached the end of the store's results")
        #expect(store.sizeAnsweredByStore == false, "two sizes are not a filter the shop can take")
    }

    /// A search with no size filter asks for one page only: there is nothing to check here.
    @Test func aSearchWithoutASizeFilterAsksForOnePage() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "8", inStock: true)]])
        let store = ShopStore(client: client)
        store.searchText = "jeans"

        await store.search()

        #expect(client.recorder.pagesAskedFor == 1)
        #expect(store.searchResults.count == 1)
        #expect(store.sizeAnsweredByStore == false)
    }

    /// When two sizes make the shop's own filtering impossible and the results run past the budget,
    /// the screen must not claim the whole catalogue was checked.
    @Test func aSearchThatRunsOutOfBudgetSaysHowFarItGot() async {
        let client = PagedSearchClient(pages: [[]], endless: true)
        let store = ShopStore(client: client)
        store.searchText = "jeans"
        store.filter.toggleSize("8")
        store.filter.toggleSize("10")

        await store.search()

        #expect(store.searchedWholeResultSet == false)
        #expect(client.recorder.pagesAskedFor == ShopStore.sizeFilterPageBudget)
        #expect(store.searchedProductLimit == 0)
    }

    /// One size is a filter the shop takes, so the search asks for a single page and the results are
    /// every product the shop has in that size. No second page is read to make up for a size the app
    /// could not send.
    @Test func oneSizeIsAnsweredByTheShopAndReadsOnePage() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "M", inStock: true)]], endless: true)
        let store = ShopStore(client: client)
        store.searchText = "tights"
        store.filter.toggleSize("M")

        await store.search()

        #expect(store.sizeAnsweredByStore)
        #expect(client.recorder.pagesAskedFor == 1)
        #expect(store.searchResults.map(\.id) == ["a"])
    }

    /// The line never claims the shop has nothing more when the page it read was not the last one.
    @Test func theResultsLineDoesNotClaimCompletenessWhenThereAreMorePages() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "M", inStock: true)]], endless: true)
        let store = ShopStore(client: client)
        store.searchText = "tights"
        store.filter.toggleSize("M")

        await store.search()

        #expect(store.searchResultsLine == "1 product in size M so far.")
    }

    /// When the shop's page was the last one, the line may say so.
    @Test func theResultsLineSaysWhenNothingIsLeft() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "M", inStock: true)]])
        let store = ShopStore(client: client)
        store.searchText = "tights"
        store.filter.toggleSize("M")

        await store.search()

        #expect(store.searchResultsLine == "1 product in size M.")
    }

    /// A plain search counts what is on screen and says so while the shop has more, so a page total is
    /// never read as the number of results.
    @Test func aPlainSearchSaysSoFarWhileThereAreMorePages() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "M", inStock: true)]], endless: true)
        let store = ShopStore(client: client)
        store.searchText = "tights"

        await store.search()

        #expect(store.searchResultsLine == "1 product so far.")
    }

    @Test func aPlainSearchWithNothingLeftCountsTheWholeSet() async {
        let client = PagedSearchClient(pages: [[product(id: "a", size: "M", inStock: true)]])
        let store = ShopStore(client: client)
        store.searchText = "tights"

        await store.search()

        #expect(store.searchResultsLine == "1 product.")
    }

    /// The filter the shop is handed: one variant option, named the way the app reads a size.
    @Test func theChosenSizeGoesToTheShopAsAVariantOption() {
        var filter = ProductFilter()
        filter.toggleSize("M")

        #expect(filter.answersSizeAtStore(text: "tights"))
        #expect(
            filter.storefrontProductFilters()
                == [StorefrontProductFilter(variantOption: .init(name: "Size", value: "M"))]
        )
    }

    /// Two sizes are not expressible: the shop combines product filters with AND.
    @Test func twoSizesAreNotSentToTheShop() {
        var filter = ProductFilter()
        filter.toggleSize("8")
        filter.toggleSize("10")

        #expect(filter.answersSizeAtStore(text: "jeans") == false)
        #expect(filter.storefrontProductFilters().isEmpty)
    }

    /// The shop's search query requires words, so a size on its own stays with the app.
    @Test func aSizeWithNoWordsStaysWithTheApp() {
        var filter = ProductFilter()
        filter.toggleSize("M")

        #expect(filter.answersSizeAtStore(text: "   ") == false)
    }

    /// A collection is sent as the collection the products are read from, which is a different query
    /// from the shop's search, so a size inside a collection keeps the older path.
    @Test func aSizeInsideACollectionStaysWithTheApp() {
        var filter = ProductFilter()
        filter.collectionHandle = "kids"
        filter.toggleSize("M")

        #expect(filter.answersSizeAtStore(text: "tights") == false)
    }

    private func product(id: String, size: String, inStock: Bool) -> Product {
        Product(
            id: id,
            handle: "handle-\(id)",
            title: "Product \(id)",
            collection: .womenswear,
            price: 100,
            sizes: [size],
            variants: [ProductVariant(id: "\(id)-v", size: size, isAvailable: inStock)]
        )
    }
}
