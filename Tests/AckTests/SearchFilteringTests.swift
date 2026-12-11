import Foundation
import Testing
@testable import Ack

@MainActor
struct SearchFilteringTests {
    private func product(
        id: String,
        title: String = "Wrap dress",
        collection: ProductCollection = .womenswear,
        price: Decimal = 300,
        sizes: [String] = ["S", "M"],
        stock: [String: Bool] = [:]
    ) -> Product {
        let variants = sizes.map { size in
            ProductVariant(id: "\(id)-\(size)", size: size, isAvailable: stock[size] ?? true)
        }
        return Product(
            id: id,
            handle: id,
            title: title,
            collection: collection,
            price: price,
            sizes: sizes,
            isAvailable: variants.contains(where: \.isAvailable),
            variants: variants
        )
    }

    @Test func aSizeFilterMatchesOnStockNotOnTheSizeList() {
        let partlySoldOut = product(id: "a", sizes: ["S", "M"], stock: ["S": false])
        var filter = ProductFilter()

        filter.sizes = ["S"]
        #expect(filter.matches(partlySoldOut) == false)

        filter.sizes = ["M"]
        #expect(filter.matches(partlySoldOut))
    }

    @Test func priceBandsCoverTheirEdges() {
        #expect(PriceBand.under150.contains(149.99))
        #expect(PriceBand.under150.contains(150) == false)
        #expect(PriceBand.from150To300.contains(150))
        #expect(PriceBand.from150To300.contains(300) == false)
        #expect(PriceBand.from300To500.contains(300))
        #expect(PriceBand.from300To500.contains(500) == false)
        #expect(PriceBand.over500.contains(500))
    }

    @Test func theAvailabilityFilterHidesProductsWithNoStock() {
        let soldOut = product(id: "a", sizes: ["S"], stock: ["S": false])
        var filter = ProductFilter()
        #expect(filter.matches(soldOut))

        filter.availableOnly = true

        #expect(filter.matches(soldOut) == false)
    }

    @Test func aDepartmentFilterKeepsOnlyThatDepartment() {
        var filter = ProductFilter()
        filter.collectionHandle = "kids"

        #expect(filter.matches(product(id: "a", collection: .kids)))
        #expect(filter.matches(product(id: "b", collection: .menswear)) == false)
    }

    @Test func everyPartOfTheFilterHasToMatch() {
        var filter = ProductFilter()
        filter.sizes = ["M"]
        filter.priceBand = .from300To500
        filter.availableOnly = true

        #expect(filter.matches(product(id: "a", price: 349.99, sizes: ["M"], stock: ["M": true])))
        #expect(filter.matches(product(id: "b", price: 649.99, sizes: ["M"], stock: ["M": true])) == false)
        #expect(filter.matches(product(id: "c", price: 349.99, sizes: ["S"], stock: ["S": true])) == false)
    }

    @Test func theActiveCountFollowsWhatIsSet() {
        var filter = ProductFilter()
        #expect(filter.isEmpty)
        #expect(filter.activeCount == 0)

        filter.sizes = ["S"]
        filter.availableOnly = true

        #expect(filter.activeCount == 2)
        #expect(filter.isEmpty == false)
    }

    @Test func sortingByPriceOrdersBothWays() {
        let cheap = product(id: "cheap", price: 100)
        let dear = product(id: "dear", price: 900)

        #expect(ProductSort.priceLowToHigh.sorted([dear, cheap]).map(\.id) == ["cheap", "dear"])
        #expect(ProductSort.priceHighToLow.sorted([cheap, dear]).map(\.id) == ["dear", "cheap"])
        #expect(ProductSort.relevance.sorted([dear, cheap]).map(\.id) == ["dear", "cheap"])
    }

    @Test func theFixtureAnswersAQueryAndPagesIt() async throws {
        let client = FixtureStorefrontClient(pageSize: 1)

        let first = try await client.products(matching: "school", first: 1, after: nil)

        #expect(first.products.count == 1)
        #expect(first.hasNextPage)
        let title = try #require(first.products.first).title
        #expect(title.localizedCaseInsensitiveContains("school"))
    }

    @Test func theFixtureMatchesDescriptionsAsWellAsTitles() async throws {
        let client = FixtureStorefrontClient(pageSize: 50)

        let page = try await client.products(matching: "kangaroo pocket", first: 50, after: nil)

        #expect(page.products.count == 1)
        #expect(page.products.first?.handle == "kids-hoodie")
    }

    @Test func aSearchRunsAgainstTheClientAndTheFilterNarrowsIt() async {
        let store = ShopStore(client: FixtureStorefrontClient(pageSize: 50))
        store.searchText = "school"

        await store.search()
        let unfiltered = store.filteredSearchResults.count
        store.filter.availableOnly = true

        #expect(unfiltered > 0)
        #expect(store.filteredSearchResults.count <= unfiltered)
    }

    @Test func clearingTheFilterBringsEveryResultBack() async {
        let store = ShopStore(client: FixtureStorefrontClient(pageSize: 50))
        store.searchText = "school"
        await store.search()
        let all = store.filteredSearchResults.count

        store.filter.priceBand = .over500
        #expect(store.filteredSearchResults.isEmpty)

        store.clearFilter()
        #expect(store.filteredSearchResults.count == all)
    }

    @Test func theSortSurvivesANewSearch() async {
        let store = ShopStore(client: FixtureStorefrontClient(pageSize: 50))
        store.sortOrder = .priceLowToHigh

        store.searchText = "school"
        await store.search()

        #expect(store.sortOrder == .priceLowToHigh)
        let prices = store.filteredSearchResults.map(\.price)
        #expect(prices == prices.sorted())
    }
}
