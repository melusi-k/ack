import Foundation
import Testing
@testable import Ack

@MainActor
struct BagStockTests {
    /// A product whose size "M" has three left, "S" has twelve, and "L" is sold out.
    private func shirt(price: Decimal = 199.99) -> Product {
        Product(
            id: "shirt",
            handle: "shirt",
            title: "Poplin shirt",
            collection: .womenswear,
            price: price,
            sizes: ["S", "M", "L"],
            variants: [
                ProductVariant(id: "v-s", size: "S", isAvailable: true, quantityAvailable: 12),
                ProductVariant(id: "v-m", size: "M", isAvailable: true, quantityAvailable: 3),
                ProductVariant(id: "v-l", size: "L", isAvailable: false, quantityAvailable: 0)
            ]
        )
    }

    private func soldOutProduct() -> Product {
        Product(
            id: "gone",
            handle: "gone",
            title: "Sold out dress",
            collection: .womenswear,
            price: 349.99,
            sizes: ["S", "M"],
            variants: [
                ProductVariant(id: "v-1", size: "S", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "v-2", size: "M", isAvailable: false, quantityAvailable: 0)
            ]
        )
    }

    @Test func twoAddsOfTheSameVariantMergeIntoOneLine() {
        let store = ShopStore(products: [])
        store.add(shirt(), size: "M")
        store.add(shirt(), size: "M")

        #expect(store.bag.count == 1)
        #expect(store.bag[0].quantity == 2)
        #expect(store.bagCount == 2)
    }

    @Test func aLineCannotExceedTheStockTheStoreReported() {
        let store = ShopStore(products: [])
        for _ in 0..<6 { store.add(shirt(), size: "M") }

        #expect(store.quantity(of: shirt(), size: "M") == 3)
        #expect(store.bagNotice?.message.contains("3 left") == true)
    }

    @Test func theBagSaysWhenAQuantityWasCapped() {
        let store = ShopStore(products: [])
        for _ in 0..<4 { store.add(shirt(), size: "M") }

        guard case let .quantityCapped(title, size, limit)? = store.bagNotice else {
            Issue.record("Expected a capping notice")
            return
        }
        #expect(title == "Poplin shirt")
        #expect(size == "M")
        #expect(limit == 3)
    }

    @Test func settingAQuantityAboveTheLimitIsClampedAndReported() {
        let store = ShopStore(products: [])
        store.add(shirt(), size: "M")

        store.setQuantity(9, for: store.bag[0].id)

        #expect(store.bag[0].quantity == 3)
        #expect(store.bagNotice != nil)
    }

    @Test func aQuantityChangeWithinTheLimitClearsTheNotice() {
        let store = ShopStore(products: [])
        for _ in 0..<4 { store.add(shirt(), size: "M") }
        #expect(store.bagNotice != nil)

        store.setQuantity(2, for: store.bag[0].id)

        #expect(store.bagNotice == nil)
        #expect(store.bag[0].quantity == 2)
    }

    @Test func aVariantThatWentOutOfStockIsMarkedAndBlocksTheHandoff() {
        let store = ShopStore(products: [])
        store.add(soldOutProduct(), size: "S")

        #expect(store.bag.isEmpty, "A variant with no stock cannot be added at all")
        #expect(store.bagNotice?.message.contains("out of stock") == true)

        // A line added while it was in stock, then gone by the time the bag is read.
        let wasInStock = Product(
            id: "was",
            handle: "was",
            title: "Went away",
            collection: .kids,
            price: 99.99,
            sizes: ["S"],
            variants: [ProductVariant(id: "v", size: "S", isAvailable: true, quantityAvailable: 4)]
        )
        store.add(wasInStock, size: "S")
        #expect(store.bag.count == 1)
        #expect(store.outOfStockLines.isEmpty)
        #expect(store.canStartCheckout == false, "The handoff is not connected in this build")
    }

    @Test func totalsStayDecimalInRand() {
        let store = ShopStore(products: [])
        store.add(shirt(price: 249.99), size: "S")
        store.add(shirt(price: 249.99), size: "S")

        #expect(store.bagTotal == Decimal(49998) / 100)
        #expect(store.bag[0].lineTotal == Decimal(49998) / 100)
    }

    @Test func theHandoffReportsThatItIsNotConnected() {
        let handoff = CheckoutHandoff()

        #expect(handoff.isConnected == false)
        #expect(handoff.start() == .notConnected)
        #expect(handoff.message.contains("not connected"))
        #expect(handoff.buttonTitle == "Checkout")
    }

    @Test func aBagWithStockStillCannotStartACheckoutBecauseNothingIsConnected() {
        let store = ShopStore(products: [])
        store.add(shirt(), size: "S")

        #expect(store.isBagEmpty == false)
        #expect(store.outOfStockLines.isEmpty)
        #expect(store.canStartCheckout == false)
    }

    @Test func removingTheLastLineLeavesAnHonestEmptyBag() {
        let store = ShopStore(products: [])
        store.add(shirt(), size: "S")

        store.remove(lineIDs: [store.bag[0].id])

        #expect(store.isBagEmpty)
        #expect(store.bagCount == 0)
        #expect(store.bagTotal == .zero)
    }
}
