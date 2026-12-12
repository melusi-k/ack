import Foundation
import Testing
@testable import Ack

struct FixtureCatalogueTests {
    @Test func servesTheBuiltInCollections() async throws {
        let client = FixtureStorefrontClient()

        let collections = try await client.collections(first: 10)

        #expect(collections.map(\.handle) == ["womenswear", "menswear", "kids", "homeware"])
    }

    @Test func pagesThroughACollectionWithCursors() async throws {
        let client = FixtureStorefrontClient(pageSize: 3)

        let first = try await client.products(inCollection: "womenswear", filter: ProductFilter(), first: 3, after: nil)
        #expect(first.products.count == 3)
        #expect(first.hasNextPage)
        let cursor = try #require(first.endCursor)

        let second = try await client.products(inCollection: "womenswear", filter: ProductFilter(), first: 3, after: cursor)
        #expect(second.products.isEmpty == false)
        #expect(Set(first.products.map(\.id)).isDisjoint(with: Set(second.products.map(\.id))))
    }

    @Test func theLastPageSaysThereIsNothingAfterIt() async throws {
        let client = FixtureStorefrontClient(pageSize: 100)

        let page = try await client.products(inCollection: "homeware", filter: ProductFilter(), first: 100, after: nil)

        #expect(page.products.count == 2)
        #expect(page.hasNextPage == false)
        #expect(page.endCursor == nil)
    }

    @Test func askingForACollectionTheFixtureDoesNotHaveIsEmpty() async throws {
        let client = FixtureStorefrontClient()

        let page = try await client.products(inCollection: "sale", filter: ProductFilter(), first: 6, after: nil)

        #expect(page.products.isEmpty)
        #expect(page.hasNextPage == false)
    }

    @Test func everySizedFixtureProductCarriesAVariantForEachSize() {
        for product in Product.fixtureCatalogue where product.sizes.isEmpty == false {
            #expect(product.variants.isEmpty == false)
            #expect(Set(product.variants.compactMap(\.size)) == Set(product.sizes))
        }
    }
}
