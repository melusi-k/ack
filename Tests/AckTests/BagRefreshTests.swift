import Foundation
import Testing
@testable import Ack

/// A store that answers by id from a fixed list and records what it was asked for, so a test can see
/// that the bag asked about every line in one call.
private struct ByIDClient: StorefrontClient, @unchecked Sendable {
    var known: [Product]
    var failure: StorefrontError?
    let asked = AskedIDs()

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        .empty
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        .empty
    }

    func products(ids: [String]) async throws -> [Product] {
        asked.record(ids)
        if let failure { throw failure }
        let wanted = Set(ids)
        return known.filter { wanted.contains($0.id) }
    }
}

private final class AskedIDs: @unchecked Sendable {
    private var calls: [[String]] = []
    private let lock = NSLock()

    func record(_ ids: [String]) {
        lock.lock()
        defer { lock.unlock() }
        calls.append(ids)
    }

    var calls_: [[String]] {
        lock.lock()
        defer { lock.unlock() }
        return calls
    }
}

private final class MemoryBagStorage: BagStorage, @unchecked Sendable {
    private var lines: [BagLine]
    private let lock = NSLock()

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
struct BagRefreshTests {
    private func product(
        id: String = "gid://shopify/Product/7",
        price: Decimal = 149.99,
        quantity: Int? = 5
    ) -> Product {
        Product(
            id: id,
            handle: "leggings",
            title: "Long Legging Black",
            collection: .kids,
            price: price,
            sizes: ["5-6 YRS"],
            variants: [
                ProductVariant(
                    id: "gid://shopify/ProductVariant/70",
                    size: "5-6 YRS",
                    isAvailable: true,
                    quantityAvailable: quantity
                )
            ]
        )
    }

    /// The point of the slice: a line saved yesterday shows what the shop says today.
    @Test func aSavedLineIsRefreshedToTodaysPriceAndStock() async {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(price: 99.99, quantity: 9), size: "5-6 YRS", quantity: 2, stockLimit: 9)
        ])
        let store = ShopStore(client: ByIDClient(known: [product(price: 149.99, quantity: 3)]), products: [], bagStorage: storage)

        await store.refreshBag()

        #expect(store.bag.first?.product.price == 149.99)
        #expect(store.bag.first?.stockLimit == 3)
        #expect(store.bag.first?.quantity == 2)
        #expect(storage.saved.first?.product.price == 149.99)
        #expect(store.bagRefreshNote == nil)
        #expect(store.missingBagProductIDs.isEmpty)
    }

    /// One call for the whole bag, not one per line.
    @Test func theWholeBagIsAskedForInOneCall() async {
        let client = ByIDClient(known: [product(id: "gid://shopify/Product/7"), product(id: "gid://shopify/Product/8")])
        let store = ShopStore(client: client, products: [], bagStorage: MemoryBagStorage(lines: [
            BagLine(product: product(id: "gid://shopify/Product/7"), size: "5-6 YRS", quantity: 1),
            BagLine(product: product(id: "gid://shopify/Product/8"), size: "5-6 YRS", quantity: 1)
        ]))

        await store.refreshBag()

        #expect(client.asked.calls_.count == 1)
        #expect(Set(client.asked.calls_.first ?? []) == ["gid://shopify/Product/7", "gid://shopify/Product/8"])
    }

    /// A product the shop no longer has stays in the bag, marked, and blocks the handoff rather than
    /// disappearing on its own.
    @Test func aLineTheShopNoLongerHasIsKeptAndMarked() async {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(id: "gid://shopify/Product/999"), size: "5-6 YRS", quantity: 1)
        ])
        let store = ShopStore(client: ByIDClient(known: []), products: [], bagStorage: storage)

        await store.refreshBag()

        #expect(store.bag.count == 1)
        #expect(store.missingBagProductIDs == ["gid://shopify/Product/999"])
        #expect(store.unavailableLines.count == 1)
        #expect(store.canStartCheckout == false)
    }

    /// A shop that cannot be reached leaves the bag as it was and says where the prices came from,
    /// rather than showing prices as if they were today's.
    @Test func aShopThatCannotBeReachedLeavesTheBagAndSaysSo() async {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(price: 99.99), size: "5-6 YRS", quantity: 1, stockLimit: 5)
        ])
        let store = ShopStore(
            client: ByIDClient(known: [], failure: .transport),
            products: [],
            bagStorage: storage
        )

        await store.refreshBag()

        #expect(store.bag.first?.product.price == 99.99)
        #expect(store.missingBagProductIDs.isEmpty)
        #expect(store.bagRefreshNote != nil)
    }

    /// The capture's own line: the bag says what it asked the shop and what came back, so a shot of
    /// a refreshed bag carries the refresh and not just the bag.
    @Test func theRefreshSaysWhatItAskedAndWhatCameBack() async {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(), size: "5-6 YRS", quantity: 1),
            BagLine(product: product(id: "gid://shopify/Product/999"), size: "5-6 YRS", quantity: 1)
        ])
        let store = ShopStore(client: ByIDClient(known: [product()]), products: [], bagStorage: storage)

        await store.refreshBag()

        #expect(store.bagRefreshSummary.contains("2 lines"))
        #expect(store.bagRefreshSummary.contains("1 no longer in the shop"))
    }

    /// The total is the money that would leave the shopper's account, so a line that cannot be bought
    /// keeps its price on its row but is not counted, and the bag says what it left out.
    @Test func theTotalCountsOnlyWhatCanBeBought() async {
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(price: 100), size: "5-6 YRS", quantity: 1),
            BagLine(product: product(id: "gid://shopify/Product/999", price: 50), size: "5-6 YRS", quantity: 1)
        ])
        let store = ShopStore(client: ByIDClient(known: [product(price: 100)]), products: [], bagStorage: storage)

        await store.refreshBag()

        #expect(store.bagTotal == 100)
        #expect(store.bagTotalNotCounted == 50)
        #expect(store.bag.count == 2)
    }

    /// A sold-out size is left out of the total for the same reason as a product the shop no longer has.
    @Test func anOutOfStockLineIsNotCountedEither() async {
        let soldOut = Product(
            id: "gid://shopify/Product/8",
            handle: "gone",
            title: "Sold out",
            collection: .kids,
            price: 80,
            sizes: ["M"],
            variants: [ProductVariant(id: "v8", size: "M", isAvailable: false, quantityAvailable: 0)]
        )
        let storage = MemoryBagStorage(lines: [
            BagLine(product: product(price: 100), size: "5-6 YRS", quantity: 1),
            BagLine(product: soldOut, size: "M", quantity: 1)
        ])
        let store = ShopStore(
            client: ByIDClient(known: [product(price: 100), soldOut]),
            products: [],
            bagStorage: storage
        )

        await store.refreshBag()

        #expect(store.bagTotal == 100)
        #expect(store.bagTotalNotCounted == 80)
    }

    /// A bag with nothing in it does not ask the shop anything.
    @Test func anEmptyBagAsksNothing() async {
        let client = ByIDClient(known: [])
        let store = ShopStore(client: client, products: [], bagStorage: MemoryBagStorage())

        await store.refreshBag()

        #expect(client.asked.calls_.isEmpty)
    }
}
