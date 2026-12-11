import Foundation
import Testing
@testable import Ack

@MainActor
struct CheckoutHandoffTests {
    private func product(variantIDs: [String: String], sizes: [String] = ["S", "M"]) -> Product {
        Product(
            id: "gid://shopify/Product/1",
            handle: "shirt",
            title: "Poplin shirt",
            collection: .womenswear,
            price: 199.99,
            sizes: sizes,
            variants: sizes.map { size in
                ProductVariant(
                    id: variantIDs[size] ?? "gid://shopify/ProductVariant/0",
                    size: size,
                    isAvailable: true,
                    quantityAvailable: 9
                )
            }
        )
    }

    @Test func theNumericPartOfAStorefrontIDIsThePermalinkSegment() {
        #expect(CartPermalink.numericVariantID("gid://shopify/ProductVariant/44684705759404") == "44684705759404")
        #expect(CartPermalink.numericVariantID("44684705759404") == "44684705759404")
        #expect(CartPermalink.numericVariantID("v-s") == nil)
        #expect(CartPermalink.numericVariantID("") == nil)
    }

    @Test func oneLineBuildsTheSingleLinePermalink() {
        let store = ShopStore(products: [])
        store.add(product(variantIDs: ["M": "gid://shopify/ProductVariant/44684705759404"]), size: "M")

        let url = CartPermalink.url(for: store.bag)

        #expect(url?.absoluteString == "https://www.ackermans.co.za/cart/44684705759404:1")
    }

    @Test func severalLinesBuildOneCommaSeparatedPermalinkInBagOrder() {
        let store = ShopStore(products: [])
        let shirt = product(variantIDs: [
            "S": "gid://shopify/ProductVariant/11111111111111",
            "M": "gid://shopify/ProductVariant/22222222222222"
        ])
        store.add(shirt, size: "S")
        store.add(shirt, size: "M")
        store.add(shirt, size: "M")

        let url = CartPermalink.url(for: store.bag)

        #expect(
            url?.absoluteString
                == "https://www.ackermans.co.za/cart/11111111111111:1,22222222222222:2"
        )
    }

    @Test func aLineWithoutAVariantIDMakesTheWholeLinkUnbuildable() {
        let store = ShopStore(products: [])
        store.add(product(variantIDs: [:]), size: "M")

        #expect(store.bag.count == 1)
        #expect(CartPermalink.url(for: store.bag) == nil)
        #expect(store.handoff.isConnected == false)
        #expect(store.canStartCheckout == false)
    }

    @Test func anEmptyBagHasNoHandoff() {
        let store = ShopStore(products: [])

        #expect(CartPermalink.url(for: store.bag) == nil)
        #expect(store.handoff.status == .notConnected)
    }

    @Test func aBagThatCanBeAddressedIsReadyAndCarriesTheURL() {
        let store = ShopStore(products: [])
        store.add(product(variantIDs: ["M": "gid://shopify/ProductVariant/44684705759404"]), size: "M")

        guard case let .ready(url) = store.handoff.status else {
            Issue.record("Expected a ready handoff")
            return
        }
        #expect(url.absoluteString.hasPrefix("https://www.ackermans.co.za/cart/44684705759404:1"))
        #expect(store.handoff.isConnected)
        #expect(store.handoff.start() == store.handoff.status)
        #expect(store.handoff.message.contains("sign in inside the store's checkout"))
        #expect(store.canStartCheckout)
    }

    @Test func anOutOfStockLineKeepsTheHandoffClosed() {
        let store = ShopStore(products: [])
        let shirt = product(variantIDs: ["M": "gid://shopify/ProductVariant/44684705759404"])
        store.add(shirt, size: "M")
        store.seedBagLineForCapture(product: shirt, size: "L", quantity: 1)

        #expect(store.outOfStockLines.count == 1)
        #expect(store.canStartCheckout == false)
    }

    @Test func completingTheSameCheckoutTwiceClearsTheBagOnce() {
        let store = ShopStore(products: [])
        store.add(product(variantIDs: ["M": "gid://shopify/ProductVariant/44684705759404"]), size: "M")
        let id = store.handoff.checkoutURL?.absoluteString ?? "checkout"

        let first = store.completeCheckout(id: id)
        let second = store.completeCheckout(id: id)

        #expect(first)
        #expect(second == false, "A repeated completion must not fire twice")
        #expect(store.isBagEmpty)
        #expect(store.bagTotal == .zero)
    }
}
