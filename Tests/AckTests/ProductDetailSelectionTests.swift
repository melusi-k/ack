import Foundation
import Testing
@testable import Ack

@MainActor
struct ProductDetailSelectionTests {
    private func product(
        sizes: [String] = ["S", "M", "L"],
        variants: [ProductVariant],
        isAvailable: Bool = true
    ) -> Product {
        Product(
            id: "gid://shopify/Product/1",
            handle: "test-product",
            title: "Test Product",
            collection: .womenswear,
            price: 119.95,
            sizes: sizes,
            isAvailable: isAvailable,
            variants: variants
        )
    }

    private func variant(_ size: String, available: Bool, quantity: Int? = nil) -> ProductVariant {
        ProductVariant(id: "v-\(size)", size: size, isAvailable: available, quantityAvailable: quantity)
    }

    @Test func thePageShowsSizesInTheOrderAShopperReadsThem() {
        let subject = product(
            sizes: ["10-11 YRS", "7-8 YRS", "9-10 YRS", "8-9 YRS"],
            variants: [
                variant("10-11 YRS", available: true, quantity: 4),
                variant("7-8 YRS", available: true, quantity: 4),
                variant("9-10 YRS", available: false),
                variant("8-9 YRS", available: true, quantity: 4)
            ]
        )
        let selection = ProductSelection(product: subject)

        #expect(selection.sizes == ["7-8 YRS", "8-9 YRS", "9-10 YRS", "10-11 YRS"])
        #expect(selection.unavailableSizes == ["9-10 YRS"])
    }

    @Test func anUnavailableSizeCannotBeChosen() {
        let subject = product(variants: [
            variant("S", available: true, quantity: 4),
            variant("M", available: false),
            variant("L", available: true, quantity: 9)
        ])
        var selection = ProductSelection(product: subject)

        let choseUnavailableSize = selection.select(size: "M")

        #expect(choseUnavailableSize == false)
        #expect(selection.selectedSize == nil)
        #expect(selection.unavailableSizes == ["M"])
    }

    @Test func aSelectionCarriedInForAnUnavailableSizeIsDropped() {
        let subject = product(variants: [
            variant("S", available: true),
            variant("M", available: false)
        ])

        let selection = ProductSelection(product: subject, selectedSize: "M")

        #expect(selection.selectedSize == nil)
        #expect(selection.canAddToBag == false)
    }

    @Test func addingNeedsAStockedSizeFirst() {
        let subject = product(variants: [
            variant("S", available: true, quantity: 12),
            variant("M", available: true, quantity: 3)
        ])
        var selection = ProductSelection(product: subject)

        #expect(selection.canAddToBag == false)

        let choseStockedSize = selection.select(size: "M")

        #expect(choseStockedSize)
        #expect(selection.canAddToBag)
        #expect(selection.selectedVariant?.size == "M")
    }

    @Test func aProductWithoutSizesCanBeAddedWithoutAChoice() {
        let subject = product(sizes: [], variants: [])
        let selection = ProductSelection(product: subject)

        #expect(selection.requiresSize == false)
        #expect(selection.canAddToBag)
    }

    @Test func lowStockNamesTheRemainingCount() {
        let subject = product(variants: [
            variant("S", available: true, quantity: 12),
            variant("M", available: true, quantity: 1)
        ])
        var selection = ProductSelection(product: subject)

        #expect(selection.stockSummary == "In stock")
        selection.select(size: "M")
        #expect(selection.stockSummary == "Low stock, 1 left")
    }

    @Test func theThresholdItselfCountsAsLowStock() {
        let subject = product(sizes: ["S"], variants: [variant("S", available: true, quantity: 5)])
        let selection = ProductSelection(product: subject, selectedSize: "S")

        #expect(selection.stockSummary == "Low stock, 5 left")
    }

    @Test func noCountIsInventedWhenTheStoreSendsNone() {
        let subject = product(variants: [variant("S", available: true), variant("M", available: true)])
        let selection = ProductSelection(product: subject)

        #expect(selection.stockSummary == "In stock")
    }

    @Test func aProductWithNoStockedVariantCannotBeAdded() {
        let subject = product(variants: [
            variant("S", available: false),
            variant("M", available: false)
        ])
        var selection = ProductSelection(product: subject)

        #expect(selection.isSoldOut)
        #expect(selection.canAddToBag == false)
        #expect(selection.stockSummary == "Out of stock")

        let choseSoldOutSize = selection.select(size: "S")

        #expect(choseSoldOutSize == false)
        #expect(selection.canAddToBag == false)
    }

    @Test func aProductWithoutVariantDetailFallsBackToItsOwnAvailability() {
        let soldOut = ProductSelection(product: product(sizes: ["S"], variants: [], isAvailable: false))
        let inStock = ProductSelection(product: product(sizes: ["S"], variants: [], isAvailable: true))

        #expect(soldOut.isSoldOut)
        #expect(soldOut.canAddToBag == false)
        #expect(inStock.isSoldOut == false)
    }
}
