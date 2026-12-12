import Testing
@testable import Ack

/// Which product connection a search belongs on. The words have to mean the same thing whether a
/// filter is on or not, so a shop-wide search with words goes to the shop's own search, which is the
/// connection the size filter needs.
struct SearchEngineTests {
    @Test func aShopWideSearchWithWordsGoesToTheShopSearch() {
        let filter = ProductFilter()

        #expect(filter.usesShopSearch(text: "tights"))
        #expect(filter.usesShopSearch(text: "  dress  "))
    }

    @Test func aSearchWithASizeStillGoesToTheShopSearch() {
        var filter = ProductFilter()
        filter.toggleSize("M")

        #expect(filter.usesShopSearch(text: "tights"))
    }

    @Test func aFilterOnItsOwnGoesToTheShopSearch() {
        var filter = ProductFilter()
        filter.inStockOnly = true

        #expect(filter.usesShopSearch(text: ""))
    }

    /// The search connection requires words, so a search with nothing to say is not sent to it.
    @Test func anEmptySearchDoesNotGoToTheShopSearch() {
        #expect(ProductFilter().usesShopSearch(text: "   ") == false)
    }

    /// A collection is the scope of the search, and its products connection is a different one.
    @Test func aSearchInsideACollectionKeepsItsOwnConnection() {
        var filter = ProductFilter()
        filter.collectionHandle = "kids"

        #expect(filter.usesShopSearch(text: "tights") == false)
    }
}
