import Foundation
import Testing
@testable import Ack

/// The sizes a shopper reads, not the order the store happened to create its variants in.
struct SizeOrderTests {

    @Test func aJumbledRunOfKidsSizesIsPutInReadingOrder() {
        let store = [
            "7-8 YRS", "13-14 YRS", "14-15 YRS", "9-10 YRS",
            "8-9 YRS", "12-13 YRS", "11-12 YRS", "10-11 YRS"
        ]

        #expect(SizeOrder.sorted(store) == [
            "7-8 YRS", "8-9 YRS", "9-10 YRS", "10-11 YRS",
            "11-12 YRS", "12-13 YRS", "13-14 YRS", "14-15 YRS"
        ])
    }

    @Test func letterSizesRunSmallestToLargest() {
        let store = ["L", "XS", "M", "XXL", "S", "XL"]

        #expect(SizeOrder.sorted(store) == ["XS", "S", "M", "L", "XL", "XXL"])
    }

    @Test func theSameSizeWrittenTwoWaysRanksTogether() {
        let store = ["2XL", "S", "XXL", "M"]

        #expect(SizeOrder.sorted(store) == ["S", "M", "2XL", "XXL"])
    }

    @Test func sizesThisRuleCannotReadKeepTheStoresOrderAfterTheRest() {
        let store = ["One size", "M", "Petite", "S"]

        #expect(SizeOrder.sorted(store) == ["S", "M", "One size", "Petite"])
    }

    @Test func aStoreOrderAlreadyInReadingOrderIsLeftAlone() {
        let store = ["S", "M", "L", "XL"]

        #expect(SizeOrder.sorted(store) == store)
    }

    @Test func sortingKeepsEverySizeItWasGiven() {
        let store = ["10", "S", "8", "One size"]

        let sorted = SizeOrder.sorted(store)

        #expect(sorted.count == store.count)
        #expect(sorted.sorted() == store.sorted())
    }

    @Test func sizesAreComparedWithoutCaseOrStraySpaces() {
        let store = [" m ", "s", "L"]

        #expect(SizeOrder.sorted(store) == ["s", " m ", "L"])
    }
}
