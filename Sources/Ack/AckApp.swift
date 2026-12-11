import SwiftUI

@main
struct AckApp: App {
    @State private var shop: ShopStore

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
        _shop = State(initialValue: ShopStore(client: client, isSampleCatalogue: configuration == nil))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(client: client)
                .environment(shop)
                .tint(AckTheme.accent)
                .task { await shop.loadCatalogue() }
        }
    }
}
