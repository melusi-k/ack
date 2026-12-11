import SwiftUI

struct ShopView: View {
    @Environment(ShopStore.self) private var shop

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    collectionChips
                    catalogueContent
                }
                .padding(.vertical, 8)
            }
            .navigationTitle("Ackermans")
            .navigationDestination(for: Product.self) { product in
                ProductDetailView(product: product)
            }
            .refreshable { await shop.loadCatalogue() }
        }
    }

    @ViewBuilder
    private var catalogueContent: some View {
        if shop.products.isEmpty, case .loading = shop.catalogueState {
            ProgressView("Loading the shop")
                .frame(maxWidth: .infinity)
                .padding(.top, 48)
        } else if shop.products.isEmpty, case .failed(let message) = shop.catalogueState {
            failureView(message)
        } else if case .collectionUnavailable = shop.catalogueState {
            ContentUnavailableView(
                "This collection is not in the app's shop channel",
                systemImage: "shippingbox",
                description: Text("The shop has it, but it is not published to the channel this app reads, so its products cannot be shown here.")
            )
            .padding(.top, 48)
        } else if shop.visibleProducts.isEmpty {
            ContentUnavailableView(
                "Nothing to show",
                systemImage: "square.grid.2x2",
                description: Text("Try another collection or clear your search.")
            )
            .padding(.top, 48)
        } else {
            grid
        }
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 16) {
            if shop.isSampleCatalogue {
                Text("Sample catalogue. Connect the store to see live products, prices and stock.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }

            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(shop.visibleProducts) { product in
                    NavigationLink(value: product) {
                        ProductCard(product: product)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            if shop.canLoadMore {
                Button("Load more") {
                    Task { await shop.loadNextPage() }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
    }

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "The shop did not load",
                systemImage: "wifi.exclamationmark",
                description: Text(message)
            )
            Button("Try again") {
                Task { await shop.loadCatalogue() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.top, 48)
    }

    private var collectionChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip(title: "All", isSelected: shop.selectedCollectionHandle == nil) {
                    Task { await shop.selectCollection(nil) }
                }
                ForEach(shop.collections) { collection in
                    chip(
                        title: collection.title,
                        isSelected: shop.selectedCollectionHandle == collection.handle
                    ) {
                        Task { await shop.selectCollection(collection.handle) }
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
            Rectangle()
                .fill(AckTheme.surface(for: product.collection))
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .overlay {
                    if let imageURL = product.imageURL {
                        AsyncImage(url: imageURL) { image in
                            image
                                .resizable()
                                .scaledToFill()
                        } placeholder: {
                            EmptyView()
                        }
                    } else {
                        Text(String(product.title.prefix(1)))
                            .font(.system(size: 44, weight: .semibold, design: .rounded))
                            .foregroundStyle(AckTheme.accent.opacity(0.5))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)

            Text(product.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            Text(Money.zar(product.price))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if product.hasStock == false {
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
        .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
}
