import SwiftUI

@main
struct AckApp: App {
    @State private var shop: ShopStore

    init() {
        let configuration = StorefrontConfiguration.load()
        let client: StorefrontClient
        if let configuration {
            client = ShopifyStorefrontClient(configuration: configuration)
        } else {
            client = FixtureStorefrontClient()
        }
        _shop = State(initialValue: ShopStore(client: client, isSampleCatalogue: configuration == nil))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(shop)
                .tint(AckTheme.accent)
                .task { await shop.loadCatalogue() }
        }
    }
}
