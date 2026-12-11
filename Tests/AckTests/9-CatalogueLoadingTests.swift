import Foundation
import Testing
@testable import Ack

/// A client that always fails, so the failure path is exercised without a network.
private struct FailingStorefrontClient: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] {
        throw StorefrontError.transport
    }

    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }
}

@MainActor
struct CatalogueLoadingTests {
    @Test func loadingTheCatalogueFillsTheGrid() async {
        let store = ShopStore(client: FixtureStorefrontClient())

        await store.loadCatalogue()

        #expect(store.catalogueState == .loaded)
        #expect(store.products.isEmpty == false)
        #expect(store.collections.count == 4)
    }

    @Test func aFailedLoadKeepsTheGridEmptyAndSaysWhy() async {
        let store = ShopStore(client: FailingStorefrontClient(), products: [])

        await store.loadCatalogue()

        guard case .failed(let message) = store.catalogueState else {
            Issue.record("Expected a failed catalogue state, got \(store.catalogueState)")
            return
        }
        #expect(message.contains("could not be reached"))
        #expect(store.products.isEmpty)
    }

    @Test func theNextPageIsAppendedWithoutDuplicates() async {
        let store = ShopStore(client: FixtureStorefrontClient(pageSize: 3))
        await store.loadCatalogue()
        let firstPageCount = store.products.count

        await store.loadNextPage()

        #expect(store.products.count > firstPageCount)
        #expect(Set(store.products.map(\.id)).count == store.products.count)
    }

    @Test func selectingACollectionReloadsThatCollection() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        await store.loadCatalogue()

        await store.selectCollection("homeware")

        #expect(store.selectedCollectionHandle == "homeware")
        #expect(store.products.isEmpty == false)
        #expect(store.products.allSatisfy { $0.collection == .homeware })
    }

    @Test func clearingTheCollectionGoesBackToTheWholeShop() async {
        let store = ShopStore(client: FixtureStorefrontClient())
        await store.selectCollection("homeware")

        await store.selectCollection(nil)

        #expect(store.selectedCollectionHandle == nil)
        #expect(store.products.count > 2)
    }

    @Test func withoutAClientTheBundledSampleStays() async {
        let store = ShopStore()

        await store.loadCatalogue()

        #expect(store.catalogueState == .loaded)
        #expect(store.products.count == Product.fixtureCatalogue.count)
    }
}

