import SwiftUI
import UIKit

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
        _shop = State(initialValue: ShopStore(client: client, isSampleCatalogue: configuration == nil))
        _wishlist = State(initialValue: WishlistStore())
        Self.styleTabBar()
    }

    /// The tab bar, made part of the app rather than a pane of glass over it.
    ///
    /// iOS 26 draws a floating tab bar out of material, and material takes its colour from whatever
    /// scrolls under it: over the store's white product photography it came out as a pale pill on a
    /// black page, with a lighter block behind the selected item. The app owns its surfaces, so the
    /// bar gets an opaque one from the same tokens as the pages, a hairline along its top, and the
    /// palette's green on the selected item. Built once at launch, and it follows the appearance
    /// because every colour in it is a token that resolves per appearance.
    @MainActor
    private static func styleTabBar() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = BrandTokens.UIKitRole.surfaceRaised
        appearance.shadowColor = BrandTokens.UIKitRole.border

        let layouts = [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ]
        for layout in layouts {
            layout.normal.iconColor = BrandTokens.UIKitRole.textSecondary
            layout.normal.titleTextAttributes = [.foregroundColor: BrandTokens.UIKitRole.textSecondary]
            layout.selected.iconColor = BrandTokens.UIKitRole.accent
            layout.selected.titleTextAttributes = [.foregroundColor: BrandTokens.UIKitRole.accent]
        }

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            ContentView(client: client)
                .environment(shop)
                .environment(wishlist)
                .tint(AckTheme.accent)
                .task { await shop.loadCatalogue() }
        }
    }
}
