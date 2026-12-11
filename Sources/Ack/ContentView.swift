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
        #if DEBUG
        .fullScreenCover(item: captureProduct) { product in
            NavigationStack {
                ProductDetailView(product: product)
            }
        }
        #endif
    }

    #if DEBUG
    /// A hook for capturing a screen on CI: launched with `-captureProduct <handle>`, the app opens
    /// that product's page as soon as the catalogue holds it. Debug builds only, and with the
    /// argument absent nothing changes.
    private var captureProduct: Binding<Product?> {
        let handle = ProcessInfo.processInfo.captureProductHandle
        return Binding(
            get: {
                guard let handle else { return nil }
                return shop.products.first { $0.handle == handle }
            },
            set: { _ in }
        )
    }
    #endif
}

#if DEBUG
private extension ProcessInfo {
    /// The handle given as `-captureProduct <handle>` on the command line, if any.
    var captureProductHandle: String? {
        guard
            let index = arguments.firstIndex(of: "-captureProduct"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }
}
#endif

#Preview {
    ContentView()
        .environment(ShopStore())
}
