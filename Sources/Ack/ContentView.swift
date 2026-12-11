import SwiftUI

struct ContentView: View {
    @Environment(ShopStore.self) private var shop

    var body: some View {
        TabView {
            Tab("Shop", systemImage: "square.grid.2x2.fill") {
                ShopView()
            }
            Tab("Search", systemImage: "magnifyingglass") {
                SearchView()
            }
            Tab("Bag", systemImage: "bag.fill") {
                BagView()
                    .badge(shop.bagCount)
            }
            Tab("Account", systemImage: "person.crop.circle") {
                AccountView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(ShopStore())
}
