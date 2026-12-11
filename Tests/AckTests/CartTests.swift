import Foundation
import Testing
@testable import Ack

@MainActor
struct CartTests {
    private func tee(price: Decimal = 100) -> Product {
        Product(id: "tee", handle: "tee", title: "Cotton crew tee", collection: .menswear, price: price, sizes: ["S", "M"])
    }

    @Test func addingTheSameSizeTwiceMergesIntoOneLine() {
        let store = ShopStore(products: [])
        store.add(tee(), size: "M")
        store.add(tee(), size: "M")

        #expect(store.bag.count == 1)
        #expect(store.bag[0].quantity == 2)
        #expect(store.bagCount == 2)
    }

    @Test func differentSizesStayAsSeparateLines() {
        let store = ShopStore(products: [])
        store.add(tee(), size: "S")
        store.add(tee(), size: "M")

        #expect(store.bag.count == 2)
        #expect(store.bagCount == 2)
        #expect(store.quantity(of: tee(), size: "S") == 1)
        #expect(store.quantity(of: tee(), size: "M") == 1)
    }

    @Test func totalSumsEveryLineTotal() {
        let store = ShopStore(products: [])
        store.add(tee(price: 249.99), size: "S")
        store.add(tee(price: 249.99), size: "M")
        store.add(tee(price: 249.99), size: "M")

        // 249.99 * 3, held as a decimal rather than a floating point product.
        #expect(store.bagTotal == Decimal(74997) / 100)
    }

    @Test func settingQuantityToZeroRemovesTheLine() {
        let store = ShopStore(products: [])
        store.add(tee(), size: "M")
        let lineID = store.bag[0].id

        store.setQuantity(0, for: lineID)

        #expect(store.isBagEmpty)
        #expect(store.bagTotal == .zero)
    }

    @Test func settingQuantityUpdatesTheTotal() {
        let store = ShopStore(products: [])
        store.add(tee(price: 129.99), size: "S")

        store.setQuantity(3, for: store.bag[0].id)

        #expect(store.bagCount == 3)
        #expect(store.bagTotal == Decimal(38997) / 100)
    }

    @Test func removingLinesByIDLeavesTheRest() {
        let store = ShopStore(products: [])
        store.add(tee(), size: "S")
        store.add(tee(), size: "M")
        let keptID = store.bag[1].id

        store.remove(lineIDs: [store.bag[0].id])

        #expect(store.bag.count == 1)
        #expect(store.bag[0].id == keptID)
    }
}
