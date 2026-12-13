import Foundation
import Testing
@testable import Ack

/// A bag kept in memory, so a test can see what the shop wrote without touching this phone's storage.
private final class MemoryBagStorage: BagStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [BagLine]

    init(lines: [BagLine] = []) {
        self.lines = lines
    }

    var saved: [BagLine] {
        lock.lock()
        defer { lock.unlock() }
        return lines
    }

    func load() -> [BagLine] {
        lock.lock()
        defer { lock.unlock() }
        return lines
    }

    func save(_ lines: [BagLine]) {
        lock.lock()
        defer { lock.unlock() }
        self.lines = lines
    }
}

@MainActor
struct BagPersistenceTests {
    private func product(price: Decimal = 149.99, inStock: Bool = true, quantity: Int? = 5) -> Product {
        Product(
            id: "gid://shopify/Product/7",
            handle: "leggings",
            title: "Long Legging Black",
            collection: .kids,
            price: price,
            sizes: ["5-6 YRS", "7-8 YRS"],
            variants: [
                ProductVariant(
                    id: "gid://shopify/ProductVariant/70",
                    size: "5-6 YRS",
                    isAvailable: inStock,
                    quantityAvailable: quantity
                ),
                ProductVariant(
                    id: "gid://shopify/ProductVariant/71",
                    size: "7-8 YRS",
                    isAvailable: inStock,
                    quantityAvailable: quantity
                )
            ]
        )
    }

    /// The point of the whole slice: what a shopper put in the bag is there when they come back.
    @Test func aLineAddedIsThereAfterTheAppStartsAgain() {
        let storage = MemoryBagStorage()
        let first = ShopStore(products: [], bagStorage: storage)
        first.add(product(), size: "5-6 YRS")

        let second = ShopStore(products: [], bagStorage: storage)

        #expect(second.bag.count == 1)
        #expect(second.bag.first?.size == "5-6 YRS")
        #expect(second.bag.first?.quantity == 1)
        #expect(second.bag.first?.variantID == "gid://shopify/ProductVariant/70")
        #expect(second.bagTotal == 149.99)
    }

    /// A quantity the shopper set is theirs, not the default one.
    @Test func aChangedQuantityIsThereAfterTheAppStartsAgain() {
        let storage = MemoryBagStorage()
        let first = ShopStore(products: [], bagStorage: storage)
        first.add(product(), size: "5-6 YRS")
        first.add(product(), size: "5-6 YRS")

        let second = ShopStore(products: [], bagStorage: storage)

        #expect(second.bag.first?.quantity == 2)
    }

    /// An emptied bag is an empty bag next launch, not the one from before.
    @Test func removingTheLastLineEmptiesTheSavedBag() {
        let storage = MemoryBagStorage()
        let store = ShopStore(products: [], bagStorage: storage)
        store.add(product(), size: "5-6 YRS")
        let lineID = store.bag.first?.id ?? ""
        store.remove(lineIDs: [lineID])

        #expect(storage.saved.isEmpty)
        #expect(ShopStore(products: [], bagStorage: storage).isBagEmpty)
    }

    /// A bag that cannot be read is an empty bag, not a crash: the shopper loses a saved bag, not the
    /// app.
    @Test func aBagThatCannotBeReadLoadsAsEmpty() {
        let suite = UserDefaults(suiteName: "bag-persistence-\(UUID().uuidString)")!
        suite.set(Data("not a bag".utf8), forKey: "bag-lines-v1")
        let storage = PhoneBagStorage(defaults: suite)

        #expect(storage.load().isEmpty)
    }

    /// What the shop keeps is what comes back: the same shape, read by a new phone storage.
    @Test func aBagWrittenByPhoneStorageReadsBack() {
        let suite = UserDefaults(suiteName: "bag-persistence-\(UUID().uuidString)")!
        let store = ShopStore(products: [], bagStorage: PhoneBagStorage(defaults: suite))
        store.add(product(), size: "7-8 YRS")

        let reloaded = ShopStore(products: [], bagStorage: PhoneBagStorage(defaults: suite))

        #expect(reloaded.bag.count == 1)
        #expect(reloaded.bag.first?.product.title == "Long Legging Black")
        #expect(reloaded.bag.first?.size == "7-8 YRS")
    }

    /// A saved line is brought up to the price and stock the store shows now, and keeps the quantity
    /// the shopper chose.
    @Test func aSavedLineIsBroughtUpToTheStoresCurrentPrice() {
        let saved = BagLine(
            product: product(price: 99.99, quantity: 9),
            size: "5-6 YRS",
            quantity: 3,
            stockLimit: 9,
            variantID: "gid://shopify/ProductVariant/70"
        )
        let storage = MemoryBagStorage(lines: [saved])
        let store = ShopStore(products: [], bagStorage: storage)

        store.replaceCatalogue([product(price: 149.99, quantity: 2)])

        #expect(store.bag.first?.product.price == 149.99)
        #expect(store.bag.first?.quantity == 3)
        #expect(store.bag.first?.stockLimit == 2)
        #expect(storage.saved.first?.product.price == 149.99)
    }

    /// A line for a product the page did not carry is left alone rather than dropped on a guess.
    @Test func aSavedLineForAProductNotOnThisPageIsKept() {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(), size: "5-6 YRS", quantity: 1, stockLimit: 5)
        ])
        let store = ShopStore(products: [], bagStorage: storage)

        store.replaceCatalogue([])

        #expect(store.bag.count == 1)
        #expect(storage.saved.count == 1)
    }
}
