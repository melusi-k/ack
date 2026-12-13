import SwiftUI

@main
struct AckApp: App {
    @State private var shop: ShopStore
    /// The saved products. On this phone, so the app owns it next to the shop store.
    @State private var wishlist: WishlistStore

    /// Built once and shared: the shop store pages the catalogue with it, and the home screen
    /// reads its carousels from the same shop.
    private let client: StorefrontClient

    init() {
        let configuration = StorefrontConfiguration.load()
        let client: StorefrontClient
        if let configuration {
            client = ShopifyStorefrontClient(configuration: configuration)
        } else {
            client = FixtureStorefrontClient()
        }
        self.client = client
        // The bag lives on this phone, so the app is where that is chosen: a store built anywhere
        // else keeps its bag in memory.
        _shop = State(
            initialValue: ShopStore(
                client: client,
                isSampleCatalogue: configuration == nil,
                bagStorage: PhoneBagStorage()
            )
        )
        _wishlist = State(initialValue: WishlistStore())
    }

    var body: some Scene {
        WindowGroup {
            ContentView(client: client)
                .environment(shop)
                .environment(wishlist)
                .tint(AckTheme.accent)
                .task {
                    await shop.loadCatalogue()
                    // What the bag's lines are worth now, once, at launch: a line left overnight
                    // should not show yesterday's price until the shopper opens the product again.
                    await shop.refreshBag()
                }
        }
    }
}
