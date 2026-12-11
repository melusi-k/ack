import SwiftUI

@main
struct AckApp: App {
    @State private var shop = ShopStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(shop)
                .tint(AckTheme.accent)
        }
    }
}
