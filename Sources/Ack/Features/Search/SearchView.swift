import SwiftUI

struct SearchView: View {
    @Environment(ShopStore.self) private var shop
    @State private var isFiltering = false

    var body: some View {
        @Bindable var shop = shop
        NavigationStack {
            Group {
                if shop.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView(
                        "Search the shop",
                        systemImage: "magnifyingglass",
                        description: Text("Look for a product, then narrow the results by department, size, price or stock.")
                    )
                } else if shop.searchResults.isEmpty, case .loading = shop.searchState {
                    ProgressView("Searching")
                        .frame(maxWidth: .infinity)
                } else if case .failed(let message) = shop.searchState {
                    failureView(message)
                } else if shop.filteredSearchResults.isEmpty {
                    ContentUnavailableView(
                        "No matches",
                        systemImage: "magnifyingglass",
                        description: Text(
                            shop.filter.isEmpty
                                ? "Nothing matches this search."
                                : "Nothing matches this search with those filters."
                        )
                    )
                } else {
                    results
                }
            }
            .navigationTitle("Search")
            .navigationDestination(for: Product.self) { product in
                ProductDetailView(product: product)
            }
            .searchable(text: $shop.searchText, prompt: "Search the shop")
            .onSubmit(of: .search) {
                Task { await shop.search() }
            }
            .toolbar { filterToolbarItem }
            .sheet(isPresented: $isFiltering) {
                SearchFilterSheet()
            }
        }
    }

    private var results: some View {
        List {
            Section {
                ForEach(shop.filteredSearchResults) { product in
                    NavigationLink(value: product) {
                        row(for: product)
                    }
                }
                if shop.canLoadMoreSearchResults {
                    Button("Load more") {
                        Task { await shop.loadMoreSearchResults() }
                    }
                }
            } header: {
                HStack {
                    Text(resultCountLabel)
                    Spacer()
                    Picker("Sort", selection: sortBinding) {
                        ForEach(ProductSort.allCases) { sort in
                            Text(sort.title).tag(sort)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .accessibilityLabel("Sort results")
                }
            }
        }
    }

    private var resultCountLabel: String {
        let count = shop.filteredSearchResults.count
        return count == 1 ? "1 result" : "\(count) results"
    }

    private func row(for product: Product) -> some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(AckTheme.surface(for: product.collection))
                .frame(width: 44, height: 56)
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
                            .font(.headline)
                            .foregroundStyle(AckTheme.accent.opacity(0.5))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(product.title)
                Text(Money.zar(product.price))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if product.hasStock == false {
                    Text("Out of stock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "The search did not run",
                systemImage: "wifi.exclamationmark",
                description: Text(message)
            )
            Button("Try again") {
                Task { await shop.search() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var filterToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                isFiltering = true
            } label: {
                Label(
                    shop.filter.activeCount == 0 ? "Filter" : "Filter, \(shop.filter.activeCount) active",
                    systemImage: shop.filter.activeCount == 0
                        ? "line.3.horizontal.decrease.circle"
                        : "line.3.horizontal.decrease.circle.fill"
                )
            }
        }
    }

    private var sortBinding: Binding<ProductSort> {
        Binding(get: { shop.sortOrder }, set: { shop.sortOrder = $0 })
    }
}

#Preview {
    SearchView()
        .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
}
