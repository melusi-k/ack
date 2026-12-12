import Foundation
import Testing
@testable import Ack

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
