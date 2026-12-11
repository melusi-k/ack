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

    @Test func searchIgnoresCaseAndSurroundingSpaces() {
        let store = ShopStore(products: catalogue)

        store.searchText = "  DRESS "

        #expect(store.visibleProducts.map(\.id) == ["1"])
    }

    @Test func searchAndCollectionCombine() {
        let store = ShopStore(products: catalogue)

        store.selectedCollection = .kids
        store.searchText = "hoodie"

        #expect(store.visibleProducts.map(\.id) == ["3"])

        store.searchText = "dress"

        #expect(store.visibleProducts.isEmpty)
    }

    @Test func clearingTheSearchShowsTheWholeCollection() {
        let store = ShopStore(products: catalogue)
        store.searchText = "nothing matches this"

        store.searchText = ""

        #expect(store.visibleProducts.count == 3)
    }
}
