import Foundation
import Testing
@testable import Ack

/// A store that answers the saved products by id, so the saved grid's refresh can be tested without
/// a network. `answer` is what it returns; `failure` makes it fail the way an unreachable store does.
private struct SavedStorefrontClient: StorefrontClient {
    let answer: [Product]
    let failure: StorefrontError?

    init(answer: [Product] = [], failure: StorefrontError? = nil) {
        self.answer = answer
        self.failure = failure
    }

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        ProductPage.empty
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        ProductPage.empty
    }

    func products(ids: [String]) async throws -> [Product] {
        if let failure { throw failure }
        return answer.filter { ids.contains($0.id) }
    }
}

/// The wishlist is the only thing in the app that has to survive a relaunch, and the Account tab's
/// rows are the only place the app sends a shopper to the store's own website. Both are small enough
/// to test whole.
struct WishlistTests {
    // MARK: - Saving

    @Test @MainActor func theHeartSavesAndUnsaves() throws {
        let wishlist = WishlistStore(defaults: Self.defaults())

        #expect(wishlist.isEmpty)
        #expect(wishlist.toggle(Self.product(id: "a")) == true)
        #expect(wishlist.count == 1)
        #expect(wishlist.contains(Self.product(id: "a")))

        #expect(wishlist.toggle(Self.product(id: "a")) == false)
        #expect(wishlist.isEmpty)
    }

    @Test @MainActor func theNewestSaveComesFirst() {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "first"))
        wishlist.toggle(Self.product(id: "second"))

        #expect(wishlist.products.map(\.id) == ["second", "first"])
    }

    @Test @MainActor func savingTheSameProductTwiceDoesNotDuplicateIt() {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "a"))
        wishlist.remove(Self.product(id: "a"))
        wishlist.toggle(Self.product(id: "a"))

        #expect(wishlist.count == 1)
    }

    // MARK: - Surviving a relaunch

    @Test @MainActor func theListIsStillThereAfterARelaunch() throws {
        let defaults = Self.defaults()
        let first = WishlistStore(defaults: defaults)
        first.toggle(Self.product(id: "kept", title: "Kept product"))

        // A second store over the same storage is what a relaunch looks like to the app.
        let relaunched = WishlistStore(defaults: defaults)

        #expect(relaunched.count == 1)
        #expect(relaunched.products.first?.id == "kept")
        #expect(relaunched.products.first?.title == "Kept product")
        #expect(relaunched.products.first?.price == Decimal(149.95))
    }

    @Test @MainActor func anEmptyStoreOverFreshStorageStartsEmpty() {
        #expect(WishlistStore(defaults: Self.defaults()).isEmpty)
    }

    // MARK: - The Account tab's store pages

    @Test func theAccountTabCarriesTheFourStorePages() {
        #expect(AccountService.all.map(\.title) == ["Delivery", "Returns", "Store locator", "Contact us"])
    }

    @Test func everyStorePageIsAnAddressOnTheStore() throws {
        for service in AccountService.all {
            let url = try #require(service.url, "\(service.title) has no readable address")
            #expect(url.scheme == "https")
            #expect(url.host() == AccountService.storeDomain)
            #expect(url.path().hasPrefix("/pages/"), "\(service.title) does not point at a store page")
        }
    }

    @Test func everyRowSaysItIsTheStoresWebsite() {
        for service in AccountService.all {
            #expect(service.detail.contains("store's website"), "\(service.title) does not say it leaves the app")
        }
    }

    // MARK: - Keeping the list honest

    @Test @MainActor func theGridAsksTheShopAndReportsAMovedPrice() async {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "a"))

        let now = Self.product(id: "a").atPriceForCapture(Decimal(129.95))
        await wishlist.refresh(using: SavedStorefrontClient(answer: [now]))

        #expect(wishlist.current(Self.product(id: "a"))?.price == Decimal(129.95))
        // Built from the app's own formatter, so the test cannot drift from how the price is written.
        #expect(wishlist.priceNote(for: Self.product(id: "a")) == "Saved at \(Money.zar(Decimal(149.95)))")
        #expect(wishlist.isMissingFromShop(Self.product(id: "a")) == false)
        #expect(wishlist.refreshNote == nil)
    }

    @Test @MainActor func aSavedProductTheShopNoLongerHasIsMarkedAndKept() async {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "gone", title: "Gone product"))

        await wishlist.refresh(using: SavedStorefrontClient(answer: []))

        #expect(wishlist.count == 1)
        #expect(wishlist.products.first?.title == "Gone product")
        #expect(wishlist.isMissingFromShop(Self.product(id: "gone")))
        #expect(wishlist.current(Self.product(id: "gone")) == nil)
        #expect(wishlist.priceNote(for: Self.product(id: "gone")) == nil)
    }

    @Test @MainActor func aShopThatCannotBeReachedKeepsTheListAndSaysWhichPricesTheseAre() async {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "a"))

        await wishlist.refresh(using: SavedStorefrontClient(failure: .transport))

        #expect(wishlist.count == 1)
        #expect(wishlist.products.first?.price == Decimal(149.95))
        #expect(wishlist.isMissingFromShop(Self.product(id: "a")) == false)
        #expect(wishlist.priceNote(for: Self.product(id: "a")) == nil)
        #expect(wishlist.refreshNote == "The shop could not be reached, so these are the prices from when you saved them.")
    }

    @Test @MainActor func aPriceThatHasNotMovedGetsNoNote() async {
        let wishlist = WishlistStore(defaults: Self.defaults())
        wishlist.toggle(Self.product(id: "a"))

        await wishlist.refresh(using: SavedStorefrontClient(answer: [Self.product(id: "a")]))

        #expect(wishlist.priceNote(for: Self.product(id: "a")) == nil)
        #expect(wishlist.isMissingFromShop(Self.product(id: "a")) == false)
    }

    @Test @MainActor func anEmptyListAsksNothing() async {
        let wishlist = WishlistStore(defaults: Self.defaults())

        await wishlist.refresh(using: SavedStorefrontClient(failure: .transport))

        #expect(wishlist.refreshNote == nil)
        #expect(wishlist.hasRefreshed == false)
    }

    // MARK: - Saving from the bag

    @Test @MainActor func savingForLaterAddsWithoutTogglingOff() {
        let wishlist = WishlistStore(defaults: Self.defaults())

        #expect(wishlist.add(Self.product(id: "a")) == true)
        #expect(wishlist.count == 1)
        // Saving the same product again must not take it off the list, which is what the heart does.
        #expect(wishlist.add(Self.product(id: "a")) == true)
        #expect(wishlist.count == 1)
        #expect(wishlist.contains(Self.product(id: "a")))
    }

    @Test @MainActor func undoingAMovePutsTheLineBackAsItWas() {
        let store = ShopStore(products: [])
        let line = BagLine(product: Self.product(id: "a"), size: "M", quantity: 2, stockLimit: 5)

        store.restore(line)

        #expect(store.bag.count == 1)
        #expect(store.bag.first?.quantity == 2)
        #expect(store.bag.first?.stockLimit == 5)
    }

    @Test func oneSavedItemIsACardLikeAnyOther() {
        // The saved grid's rule, not its pixels: a maximum as well as a minimum, so the single saved
        // product a new shopper meets first is a card and not a full-width banner. The pixels are
        // checked on the capture shot.
        // Two fixed columns, so one saved product is half the screen like any other card rather
        // than a full-width banner. The pixels are checked on the capture shot.
        #expect(SavedView.columns.count == 2)
        for column in SavedView.columns {
            guard case .flexible = column.size else {
                Issue.record("the saved grid is not two flexible columns")
                return
            }
        }
    }

    // MARK: - Fixtures

    private static func defaults() -> UserDefaults {
        let suite = "wishlist-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private static func product(id: String, title: String = "Test product") -> Product {
        Product(
            id: id,
            handle: id,
            title: title,
            collection: .womenswear,
            price: Decimal(149.95),
            sizes: ["M"],
            isAvailable: true,
            variants: [ProductVariant(id: "\(id)-m", size: "M", isAvailable: true)]
        )
    }
}
