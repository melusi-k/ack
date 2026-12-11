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
}

/// A store that answers the shop-wide query but has no such collection in the channel this app
/// reads. The store having the collection and this app being able to see it are different facts.
private struct CollectionMissingStorefrontClient: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] {
        [StorefrontCollection(id: "gid://shopify/Collection/1", handle: "beauty", title: "Beauty")]
    }

    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage {
        guard let handle else {
            return ProductPage(products: Product.fixtureCatalogue, hasNextPage: false, endCursor: nil)
        }
        return ProductPage.missing(collection: handle)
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

    /// The case the suite never covered: a store handle that is not one of the app's department
    /// names. "beauty" is a real collection on the live shop and the app used to empty the grid for
    /// it, because it compared the handle to a department raw value.
    @Test func aStoreHandleThatIsNotADepartmentStillListsItsProducts() async {
        let beautyProduct = Product(
            id: "gid://shopify/Product/9",
            handle: "baby-jelly-500ml",
            title: "Baby Jelly 500ml",
            collection: .other,
            collectionHandles: ["beauty", "beauty-baby-kids"],
            price: 74.95
        )
        let client = FixtureStorefrontClient(
            catalogue: [beautyProduct],
            collections: [StorefrontCollection(id: "gid://shopify/Collection/1", handle: "beauty", title: "Beauty")]
        )
        let store = ShopStore(client: client)

        await store.loadCatalogue()
        await store.selectCollection("beauty")

        #expect(store.selectedCollectionHandle == "beauty")
        #expect(store.catalogueState == .loaded)
        #expect(store.products.count == 1)
        #expect(store.visibleProducts.map(\.handle) == ["baby-jelly-500ml"])
    }

    /// A collection the store does not return for this channel must not read as an empty shelf.
    @Test func aCollectionMissingFromTheChannelSaysSoRatherThanShowingNothing() async {
        let store = ShopStore(client: CollectionMissingStorefrontClient())

        await store.loadCatalogue()
        await store.selectCollection("beauty")

        #expect(store.catalogueState == .collectionUnavailable)
        #expect(store.products.isEmpty)
    }
}
