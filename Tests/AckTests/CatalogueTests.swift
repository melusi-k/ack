import Foundation
import Testing
@testable import Ack

@MainActor
struct CatalogueTests {
    private let catalogue = [
        Product(id: "1", handle: "wrap-dress", title: "Wrap dress", collection: .womenswear, price: 349.99),
        Product(id: "2", handle: "cotton-tee", title: "Cotton crew tee", collection: .menswear, price: 129.99),
        Product(id: "3", handle: "kids-hoodie", title: "Kids hoodie", collection: .kids, price: 199.99)
    ]

    @Test func selectingACollectionFiltersTheGrid() {
        let store = ShopStore(products: catalogue)

        store.selectedCollection = .menswear

        #expect(store.visibleProducts.map(\.id) == ["2"])
    }

    /// The search field lives on the Search tab, and it used to filter the catalogue as well. Words
    /// left in it emptied every department and every shop, with no search box on screen to explain
    /// why, so a live shop looked broken. The catalogue is not a search result.
    @Test func theSearchFieldDoesNotFilterTheCatalogue() {
        let store = ShopStore(products: catalogue)

        store.searchText = "  DRESS "

        #expect(store.visibleProducts.count == 3)
    }

    @Test func aCollectionStillFiltersTheGridWhileSearchHoldsWords() {
        let store = ShopStore(products: catalogue)

        store.selectedCollection = .kids
        store.searchText = "dress"

        #expect(store.visibleProducts.map(\.id) == ["3"])
    }

    @Test func wordsThatMatchNothingLeaveTheCatalogueAlone() {
        let store = ShopStore(products: catalogue)
        store.searchText = "nothing matches this"

        #expect(store.visibleProducts.count == 3)
    }
}
