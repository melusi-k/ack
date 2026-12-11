import SwiftUI

struct ShopView: View {
    @Environment(ShopStore.self) private var shop

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    collectionChips

                    if shop.visibleProducts.isEmpty {
                        ContentUnavailableView(
                            "Nothing to show",
                            systemImage: "square.grid.2x2",
                            description: Text("Try another collection or clear your search.")
                        )
                        .padding(.top, 48)
                    } else {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(shop.visibleProducts) { product in
                                NavigationLink(value: product) {
                                    ProductCard(product: product)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 8)
            }
            .navigationTitle("Ackermans")
            .navigationDestination(for: Product.self) { product in
                ProductDetailView(product: product)
            }
        }
    }

    private var collectionChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip(title: "All", isSelected: shop.selectedCollection == nil) {
                    shop.selectedCollection = nil
                }
                ForEach(ProductCollection.allCases) { collection in
                    chip(title: collection.title, isSelected: shop.selectedCollection == collection) {
                        shop.selectedCollection = collection
                    }
                }
            }
            .padding(.horizontal)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AckTheme.accent : Color(uiColor: .secondarySystemBackground), in: Capsule())
                .foregroundStyle(isSelected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ProductCard: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AckTheme.surface(for: product.collection))
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .overlay {
                    Text(String(product.title.prefix(1)))
                        .font(.system(size: 44, weight: .semibold, design: .rounded))
                        .foregroundStyle(AckTheme.accent.opacity(0.5))
                }
                .accessibilityHidden(true)

            Text(product.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            Text(Money.zar(product.price))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !product.isAvailable {
                Text("Out of stock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ShopView()
        .environment(ShopStore())
}
