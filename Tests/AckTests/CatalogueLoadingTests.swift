import Foundation
import Testing
@testable import Ack

/// A client that always fails, so the failure path is exercised without a network.
private struct FailingStorefrontClient: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] {
        throw StorefrontError.transport
    }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        throw StorefrontError.transport
    }
}

/// A store that answers the shop-wide query but has no such collection in the channel this app
/// reads. The store having the collection and this app being able to see it are different facts.
private struct CollectionMissingStorefrontClient: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] {
        [StorefrontCollection(id: "gid://shopify/Collection/1", handle: "beauty", title: "Beauty")]
    }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        guard let handle else {
            return ProductPage(products: Product.fixtureCatalogue, hasNextPage: false, endCursor: nil)
        }
        return ProductPage.missing(collection: handle)
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        ProductPage(products: Product.fixtureCatalogue, hasNextPage: false, endCursor: nil)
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

    // MARK: - The pill row from the site's nav

    @Test func theNavMappingKeepsTheSitesOrderAndDropsWhatHasNoHandle() throws {
        #expect(ShopNavigation.departments.map(\.title) == [
            "Men", "Women", "Beauty", "Baby", "Kids", "CUBE", "School", "Homeware", "Cell & Tech"
        ])

        let handles = ShopNavigation.departments.map(\.handle)
        #expect(Set(handles).count == handles.count)
        #expect(ShopNavigation.departments.allSatisfy { $0.subcategories.isEmpty == false })

        // Promotions has no products, so it is not a department pill.
        #expect(ShopNavigation.department(for: "promotions") == nil)

        // These two nav links are pages, not collections, so they have no handle and are not listed.
        let homeware = try #require(ShopNavigation.department(for: "homeware"))
        #expect(homeware.subcategories.contains { $0.title == "Sale" } == false)

        let cellAndTech = try #require(ShopNavigation.department(for: "connect"))
        #expect(cellAndTech.subcategories.contains { $0.title == "Gaming and Media" } == false)

        let subcategoryHandles = ShopNavigation.departments.flatMap { $0.subcategories.map(\.handle) }
        #expect(subcategoryHandles.allSatisfy { $0.isEmpty == false })
    }

    @Test func openingADepartmentNamesTheScreenAndLoadsItsProducts() async throws {
        let jelly = Product(
            id: "gid://shopify/Product/9",
            handle: "baby-jelly-500ml",
            title: "Baby Jelly 500ml",
            collection: .other,
            collectionHandles: ["beauty"],
            price: 74.95
        )
        let store = ShopStore(client: FixtureStorefrontClient(catalogue: [jelly]))
        await store.loadCatalogue()
        #expect(store.screenTitle == "Ackermans")

        let beauty = try #require(ShopNavigation.department(for: "beauty"))
        await store.selectDepartment(beauty)

        #expect(store.screenTitle == "Beauty")
        #expect(store.selectedDepartment?.handle == "beauty")
        #expect(store.products.count == 1)
        #expect(store.visibleProducts.count == 1)
    }

    @Test func choosingASubcategoryNarrowsTheDepartment() async {
        let lipstick = Product(
            id: "p1", handle: "lipstick", title: "Lipstick", collection: .other,
            collectionHandles: ["beauty", "beauty-makeup"], price: 49.95
        )
        let soap = Product(
            id: "p2", handle: "soap", title: "Soap", collection: .other,
            collectionHandles: ["beauty"], price: 19.95
        )
        let store = ShopStore(client: FixtureStorefrontClient(catalogue: [lipstick, soap]))

        await store.selectDepartment(ShopNavigation.department(for: "beauty"))
        #expect(store.visibleProducts.count == 2)

        await store.selectCollection("beauty-makeup")

        #expect(store.visibleProducts.map(\.handle) == ["lipstick"])
        #expect(store.screenTitle == "Beauty")
    }

    @Test func switchingDepartmentClearsTheSubcategoryFilter() async {
        let soap = Product(
            id: "p2", handle: "soap", title: "Soap", collection: .other,
            collectionHandles: ["beauty", "beauty-makeup"], price: 19.95
        )
        let store = ShopStore(client: FixtureStorefrontClient(catalogue: [soap]))

        await store.selectDepartment(ShopNavigation.department(for: "beauty"))
        await store.selectCollection("beauty-makeup")
        await store.selectDepartment(ShopNavigation.department(for: "women"))

        #expect(store.selectedCollectionHandle == nil)
        #expect(store.screenTitle == "Women")
    }
}
