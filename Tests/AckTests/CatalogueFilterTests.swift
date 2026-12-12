import Foundation
import Testing
@testable import Ack

/// A storefront that answers the catalogue from a list and records the filter it was handed, so a
/// test can see what the catalogue screen asked the shop for.
private struct RecordingCatalogueClient: StorefrontClient, @unchecked Sendable {
    var pages: [[Product]]
    let recorder = FilterRecorder()

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        recorder.record(filter)
        let index = recorder.count - 1
        let products = index < pages.count ? pages[index] : []
        let hasNext = index + 1 < pages.count
        return ProductPage(products: products, hasNextPage: hasNext, endCursor: hasNext ? "cursor-\(index)" : nil)
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage { .empty }
}

private final class FilterRecorder: @unchecked Sendable {
    private var filters: [ProductFilter] = []
    private let lock = NSLock()

    func record(_ filter: ProductFilter) {
        lock.lock()
        defer { lock.unlock() }
        filters.append(filter)
    }

    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return filters.count
    }

    var last: ProductFilter? {
        lock.lock()
        defer { lock.unlock() }
        return filters.last
    }
}

@MainActor
struct CatalogueFilterTests {
    /// The catalogue hands its filter to the shop, which is what lets a collection answer a size
    /// exactly instead of the app checking a page of products.
    @Test func theCataloguePassesItsFilterToTheShop() async {
        let page = [product(id: "a", size: "M", inStock: true)]
        let client = RecordingCatalogueClient(pages: [page, page])
        let store = ShopStore(client: client)

        // The screen's own order: the shopper opens a collection, then narrows it from the filter
        // sheet, which asks the shop again. Opening a collection clears what the last one was
        // narrowed by, so a filter set before that point is gone by design.
        await store.selectCollection("kids")
        store.catalogueFilter.toggleSize("M")
        store.catalogueFilter.inStockOnly = true
        await store.loadCatalogue()

        #expect(client.recorder.last?.sizes == ["M"])
        #expect(client.recorder.last?.inStockOnly == true)
        #expect(store.products.map(\.id) == ["a"])
    }

    /// A filter chosen in one department is not carried into the next.
    @Test func openingADepartmentClearsTheCatalogueFilter() async {
        let client = RecordingCatalogueClient(pages: [[product(id: "a", size: "M", inStock: true)]])
        let store = ShopStore(client: client)
        store.catalogueFilter.toggleSize("M")

        if let department = ShopNavigation.departments.first {
            await store.selectDepartment(department)
        }

        #expect(store.catalogueFilter.isClear)
    }

    /// The whole shop's products connection takes no filters, so the sheet is only offered where the
    /// store can apply them.
    @Test func theFilterControlIsOnlyOfferedForACollection() async {
        let client = RecordingCatalogueClient(pages: [[]])
        let store = ShopStore(client: client)

        #expect(store.canFilterCatalogue == false)

        await store.selectCollection("kids")

        #expect(store.canFilterCatalogue)
    }

    /// What the shop is asked for when a collection is narrowed: the size as a variant option, the
    /// availability, and the price range, all in the shape the collection connection takes.
    @Test func theCollectionFilterCarriesSizeStockAndPrice() {
        var filter = ProductFilter()
        filter.toggleSize("M")
        filter.inStockOnly = true
        filter.priceRange = PriceRange(minimum: 100, maximum: 300)

        let filters = filter.collectionProductFilters()

        #expect(filters.count == 3)
        #expect(filters[0].variantOption?.name == "Size")
        #expect(filters[0].variantOption?.value == "M")
        #expect(filters[1].available == true)
        #expect(filters[2].price?.min == 100)
        #expect(filters[2].price?.max == 300)
    }

    /// Two sizes cannot go to the shop at once, so the size filter is left out and the app checks the
    /// products that come back.
    @Test func twoSizesAreNotSentToTheCollection() {
        var filter = ProductFilter()
        filter.toggleSize("8")
        filter.toggleSize("10")

        #expect(filter.collectionProductFilters().isEmpty)
    }

    private func product(id: String, size: String, inStock: Bool) -> Product {
        Product(
            id: id,
            handle: "handle-\(id)",
            title: "Product \(id)",
            collection: .kids,
            collectionHandles: ["kids"],
            price: 100,
            sizes: [size],
            variants: [ProductVariant(id: "\(id)-v", size: size, isAvailable: inStock)]
        )
    }
}
