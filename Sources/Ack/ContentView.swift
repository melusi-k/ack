import SwiftUI

struct ContentView: View {
    /// The storefront the home screen reads its carousels from. The app builds it once and hands
    /// the same one to the shop store, so both see the same shop.
    let client: any StorefrontClient

    @Environment(ShopStore.self) private var shop

    var body: some View {
        TabView {
            Tab("Shop", systemImage: "square.grid.2x2.fill") {
                NavigationStack {
                    HomeFeedView(source: Self.homeContent, client: client)
                        .navigationDestination(for: ShopRoute.self) { route in
                            switch route {
                            case .catalogue(let handle):
                                ShopView(initialDepartmentHandle: handle)
                            case .product(let product):
                                ProductDetailView(product: product)
                            }
                        }
                }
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

    /// The home screen's blocks. The capture that ships with the app answers today; swapping in
    /// `MetaobjectHomeContentSource` is the one-line change when the shop publishes the definition.
    private static let homeContent: any HomeContentSource = { () -> any HomeContentSource in
        do {
            return try CapturedHomeContentSource.bundled()
        } catch {
            return MissingHomeContentSource()
        }
    }()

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
    ContentView(client: FixtureStorefrontClient())
        .environment(ShopStore())
}
