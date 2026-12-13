import Foundation
import Testing
@testable import Ack

/// The product page asks the shop what a product is now, rather than trusting the list it came from.
/// These cover the answer the shop gives back, and the case where it cannot be asked at all.
@MainActor
struct ProductPageRefreshTests {
    private let dress = Product(
        id: "1",
        handle: "wrap-dress",
        title: "Wrap dress",
        collection: .womenswear,
        price: 349.99,
        sizes: ["S", "M"],
        variants: [
            ProductVariant(id: "1-S", size: "S", isAvailable: true, quantityAvailable: 4),
            ProductVariant(id: "1-M", size: "M", isAvailable: true, quantityAvailable: 2)
        ]
    )

    /// The same dress as the shop describes it a day later: the small is gone and the price moved.
    private var soldOutSmall: Product {
        Product(
            id: "1",
            handle: "wrap-dress",
            title: "Wrap dress",
            collection: .womenswear,
            price: 299.99,
            sizes: ["S", "M"],
            variants: [
                ProductVariant(id: "1-S", size: "S", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "1-M", size: "M", isAvailable: true, quantityAvailable: 2)
            ]
        )
    }

    @Test func asksTheShopForTheProductById() async {
        let shop = ShopStore(client: FixtureStorefrontClient(catalogue: [soldOutSmall]))

        let fresh = await shop.freshProduct(id: "1")

        #expect(fresh?.price == 299.99)
        #expect(fresh?.availableSizes == ["M"])
    }

    @Test func answersNothingForAProductTheShopNoLongerHas() async {
        let shop = ShopStore(client: FixtureStorefrontClient(catalogue: [soldOutSmall]))

        let fresh = await shop.freshProduct(id: "gone")

        #expect(fresh == nil)
    }

    /// A store that cannot be asked answers nothing, so the page keeps the copy it was handed rather
    /// than blanking or claiming the product is gone.
    @Test func answersNothingWhenTheShopCannotBeAsked() async {
        let shop = ShopStore(client: StoreThatCannotAnswerByID())

        let fresh = await shop.freshProduct(id: "1")

        #expect(fresh == nil)
    }

    /// The shop's fresh answer replaces the copy the list handed over: the price the shopper is asked
    /// to pay is the shop's price now, and a size that has sold out cannot stay chosen.
    @Test func theFreshAnswerDropsASizeThatHasSoldOut() {
        let chosen = ProductSelection(product: dress, selectedSize: "S")
        #expect(chosen.selectedSize == "S")

        let refreshed = ProductSelection(product: soldOutSmall, selectedSize: chosen.selectedSize)

        #expect(refreshed.selectedSize == nil)
        #expect(refreshed.unavailableSizes == ["S"])
        #expect(refreshed.product.price == 299.99)
    }
}

/// A store that can list products but cannot answer by id: the live client's shape before a shop
/// domain and token are configured.
private struct StoreThatCannotAnswerByID: StorefrontClient {
    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        .empty
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        .empty
    }
}
