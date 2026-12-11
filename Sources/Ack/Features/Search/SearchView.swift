import SwiftUI

struct SearchView: View {
    @Environment(ShopStore.self) private var shop

    var body: some View {
        @Bindable var shop = shop
        NavigationStack {
            List(shop.visibleProducts) { product in
                NavigationLink(value: product) {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AckTheme.surface(for: product.collection))
                            .frame(width: 44, height: 56)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(product.title)
                            Text(Money.zar(product.price))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .overlay {
                if shop.visibleProducts.isEmpty {
                    ContentUnavailableView.search(text: shop.searchText)
                }
            }
            .navigationTitle("Search")
            .navigationDestination(for: Product.self) { product in
                ProductDetailView(product: product)
            }
            .searchable(text: $shop.searchText, prompt: "Search the shop")
        }
    }
}

#Preview {
    SearchView()
        .environment(ShopStore())
}
