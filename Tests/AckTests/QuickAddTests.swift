import Foundation
import Testing
@testable import Ack

@MainActor
struct QuickAddTests {
    private func product(
        sizes: [String] = [],
        variants: [ProductVariant] = [],
        isAvailable: Bool = true,
        title: String = "Poplin shirt"
    ) -> Product {
        Product(
            id: "gid://shopify/Product/1",
            handle: "shirt",
            title: title,
            collection: .womenswear,
            price: 199.99,
            sizes: sizes,
            isAvailable: isAvailable,
            variants: variants
        )
    }

    private func variant(_ size: String, available: Bool = true, count: Int? = 9) -> ProductVariant {
        ProductVariant(
            id: "variant-\(size)",
            size: size,
            isAvailable: available,
            quantityAvailable: count
        )
    }

    @Test func aProductSoldInOneSizeIsAddedWithoutAsking() {
        let shirt = product(
            sizes: ["M"],
            variants: [variant("M", count: 4)]
        )

        #expect(QuickAdd.forProduct(shirt) == .addDirectly(size: "M"))
    }

    @Test func aProductWithSeveralSizesAsksAndOffersOnlyWhatCanBeBought() {
        let shirt = product(
            sizes: ["S", "M", "L"],
            variants: [variant("S", available: false, count: 0), variant("M"), variant("L")]
        )

        #expect(QuickAdd.forProduct(shirt) == .chooseSize(["M", "L"]))
        #expect(QuickAdd.forProduct(shirt).asksForSize)
    }

    @Test func aProductWithSeveralSizesAsksEvenWhenOnlyOneCanBeBought() {
        let shirt = product(
            sizes: ["S", "M", "L"],
            variants: [variant("S", available: false, count: 0), variant("M"), variant("L", available: false, count: 0)]
        )

        // The store's size list says this product comes in three sizes, so quick add does not
        // quietly pick the only one left; it puts that one size to the shopper.
        #expect(QuickAdd.forProduct(shirt) == .chooseSize(["M"]))
    }

    @Test func theSizeChoiceShowsEverySizeTheStoreListsAndMarksTheOnesItCannotSell() {
        let shirt = product(
            sizes: ["10-11 YRS", "7-8 YRS", "8-9 YRS"],
            variants: [
                variant("10-11 YRS", available: false, count: 0),
                variant("7-8 YRS"),
                variant("8-9 YRS")
            ]
        )

        let choices = QuickAdd.choices(for: shirt)

        // Reading order, and the size the store cannot sell is still in the list.
        #expect(choices.map(\.size) == ["7-8 YRS", "8-9 YRS", "10-11 YRS"])
        #expect(choices.map(\.isAvailable) == [true, true, false])
    }

    @Test func theSizeChoiceOffersNothingForAProductWithNothingToChoose() {
        let bag = product(sizes: [], variants: [])

        #expect(QuickAdd.choices(for: bag).isEmpty)
    }

    @Test func aProductWithNoStockOffersNoQuickAdd() {
        let shirt = product(
            sizes: ["S", "M"],
            variants: [variant("S", available: false, count: 0), variant("M", available: false, count: 0)]
        )

        #expect(QuickAdd.forProduct(shirt) == .unavailable)
        #expect(QuickAdd.forProduct(shirt).asksForSize == false)
    }

    @Test func aProductTheStoreListsWithoutSizesIsAddedAsOneSize() {
        let bag = product(sizes: [], variants: [], isAvailable: true)

        #expect(QuickAdd.forProduct(bag) == .addDirectly(size: QuickAdd.oneSize))
    }

    @Test func aProductWithoutSizesThatIsUnavailableOffersNoQuickAdd() {
        let bag = product(sizes: [], variants: [], isAvailable: false)

        #expect(QuickAdd.forProduct(bag) == .unavailable)
    }

    @Test func quickAddPutsTheChosenSizeInTheBag() {
        let shirt = product(
            sizes: ["S", "M"],
            variants: [variant("S"), variant("M")]
        )
        let store = ShopStore(products: [shirt])

        guard case let .chooseSize(sizes) = QuickAdd.forProduct(shirt) else {
            Issue.record("Expected a size choice")
            return
        }
        #expect(sizes == ["S", "M"])

        store.add(shirt, size: "M")

        #expect(store.bag.count == 1)
        #expect(store.bag.first?.size == "M")
        #expect(store.bagCount == 1)
    }

    @Test func quickAddStopsAtTheStockTheStoreReported() {
        let shirt = product(
            sizes: ["M"],
            variants: [variant("M", count: 1)]
        )
        let store = ShopStore(products: [shirt])

        guard case let .addDirectly(size) = QuickAdd.forProduct(shirt) else {
            Issue.record("Expected a direct add")
            return
        }

        store.add(shirt, size: size)
        store.add(shirt, size: size)

        #expect(store.bagCount == 1)
        #expect(store.bagNotice != nil, "A second add past the stock must be said, not swallowed")
    }
}
