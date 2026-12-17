import SwiftUI

struct SearchView: View {
    @Environment(ShopStore.self) private var shop
    @State private var isShowingFilters = false
    /// Taps on the Search tab while it is already showing.
    @Environment(TabReselection.self) private var reselection

    var body: some View {
        @Bindable var bindableShop = shop
        NavigationStack {
            content
                .navigationTitle("Search")
                .navigationDestination(for: Product.self) { product in
                    ProductDetailView(product: product)
                }
                .searchable(text: $bindableShop.searchText, prompt: "Search the shop")
                .onSubmit(of: .search) {
                    Task { await shop.search() }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        filterButton
                    }
                }
                .sheet(isPresented: $isShowingFilters) {
                    FilterSheet(
                        filter: $bindableShop.filter,
                        subject: "results",
                        categories: Self.categories,
                        sizes: FilterSizes.options(for: shop.searchResults, including: shop.filter.sizes)
                    ) {
                        await shop.search()
                    }
                }
                .task { showFiltersForCapture() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch shop.searchState {
        case .idle:
            ContentUnavailableView(
                "Search the shop",
                systemImage: "magnifyingglass",
                description: Text("Type what you are looking for, or narrow the catalogue with filters.")
            )
        case .searching:
            // A sentence rather than a spinner, in the same voice as the empty and failed states.
            Text("Looking through the shop…")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal)
                .accessibilityIdentifier("search-loading-note")
        case .failed(let message):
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
        case .results:
            results
        }
    }

    @ViewBuilder
    private var results: some View {
        if shop.searchResults.isEmpty {
            ContentUnavailableView(
                "No products match",
                systemImage: "line.3.horizontal.decrease.circle",
                description: Text("Try different words, or clear the filters and search again.")
            )
        } else {
            ScrollViewReader { proxy in
            List {
                if shop.filter.isClear == false {
                    Section {
                        HStack {
                            Text(filterSummary)
                            Spacer()
                            Button("Clear") {
                                Task { await shop.clearFilters() }
                            }
                        }
                        .font(.footnote)
                    }
                }
                Section {
                    Text(shop.searchResultsLine)
                        .id(TabTop.marker)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #if DEBUG
                    // What the search asked the store for, for a capture. Not app copy: a tester's
                    // build is a debug build, and a page-budget line in the results is something the
                    // shopper reads. It shows only when the launch asks for capture notes.
                    if CaptureNotes.isOn, shop.lastSearchScanNote.isEmpty == false {
                        Text(shop.lastSearchScanNote)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .accessibilityIdentifier("capture-search-note")
                    }
                    #endif
                    ForEach(shop.searchResults) { product in
                        NavigationLink(value: product) {
                            SearchResultRow(product: product)
                        }
                    }
                    if shop.canLoadMoreSearchResults {
                        Button("Load more") {
                            Task { await shop.loadMoreSearchResults() }
                        }
                    }
                }
            }
            .onChange(of: reselection.count(for: .search)) { _, _ in
                withAnimation { proxy.scrollTo(TabTop.marker, anchor: .top) }
            }
            }
        }
    }

    private var filterButton: some View {
        Button {
            isShowingFilters = true
        } label: {
            Label(
                shop.filter.activeCount == 0 ? "Filters" : "Filters (\(shop.filter.activeCount))",
                systemImage: shop.filter.activeCount == 0
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
    }

    /// The categories the search can narrow to, taken from the site's own departments: the same
    /// handles the shop's pills open, so a category means one thing everywhere in the app.
    private static let categories = ShopNavigation.departments.map {
        FilterCategory(title: $0.title, handle: $0.handle)
    }

    /// A hook for capturing the sheet on CI: launched with `-captureFilterSheet`, the search screen
    /// opens its filters once it has drawn, because a capture cannot tap. Debug builds only.
    private func showFiltersForCapture() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureFilterSheet") else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            isShowingFilters = true
        }
        #endif
    }

    /// How many filters are narrowing the results, in words rather than as a bare number.
    private var filterSummary: String {
        let count = shop.filter.activeCount
        return count == 1 ? "1 filter is narrowing these results" : "\(count) filters are narrowing these results"
    }
}

/// One search result: the store's own thumbnail when it has one, and nothing where the thumbnail
/// would be when it does not.
///
/// A grey tile where a photo should be reads as a product image that failed to load, which is not
/// what is happening: the store simply has no picture for that product. So the row only ever draws an
/// image the store actually returned, and keeps the space free otherwise.
private struct SearchResultRow: View {
    let product: Product

    var body: some View {
        HStack(spacing: 12) {
            if let imageURL = product.imageURL {
                AsyncImage(url: imageURL) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                    }
                }
                .frame(width: 44, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
            }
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
}

#Preview {
    SearchView()
        .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
        .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
