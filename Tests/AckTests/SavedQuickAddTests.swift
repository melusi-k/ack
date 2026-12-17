import Foundation
import Testing
@testable import Ack

/// Guards what the wishlist offers beside a saved product.
///
/// The saved grid offers the same quick add a product card does, with one difference: a product the
/// shop no longer has offers none, because the copy saved on the phone can still say it is in stock
/// and adding it would put a line in the bag the shop cannot fulfil.
struct SavedQuickAddTests {
    private func product(
        sizes: [String] = [],
        variants: [ProductVariant] = [],
        isAvailable: Bool = true
    ) -> Product {
        Product(
            id: "gid://shopify/Product/7",
            handle: "saved-shirt",
            title: "Saved shirt",
            collection: .womenswear,
            price: 149.99,
            sizes: sizes,
            isAvailable: isAvailable,
            variants: variants
        )
    }

    private func variant(_ size: String, available: Bool = true) -> ProductVariant {
        ProductVariant(id: "variant-\(size)", size: size, isAvailable: available, quantityAvailable: 6)
    }

    @Test func aSavedProductTheShopStillHasOffersTheSameAddAsAnyCard() {
        let shirt = product(sizes: ["M"], variants: [variant("M")])

        #expect(QuickAdd.forSaved(shirt, isMissingFromShop: false) == QuickAdd.forProduct(shirt))
        #expect(QuickAdd.forSaved(shirt, isMissingFromShop: false) == .addDirectly(size: "M"))
    }

    @Test func aSavedProductWithSeveralSizesStillAsksForOne() {
        let shirt = product(sizes: ["S", "M"], variants: [variant("S"), variant("M")])

        #expect(QuickAdd.forSaved(shirt, isMissingFromShop: false).asksForSize)
    }

    @Test func aSavedProductTheShopNoLongerHasOffersNoAdd() {
        let gone = product(sizes: ["M"], variants: [variant("M")])

        #expect(QuickAdd.forSaved(gone, isMissingFromShop: true) == .unavailable)
    }

    @Test func aSavedProductWithNoStockOffersNoAdd() {
        let soldOut = product(sizes: ["M"], variants: [variant("M", available: false)], isAvailable: false)

        #expect(QuickAdd.forSaved(soldOut, isMissingFromShop: false) == .unavailable)
    }
}
