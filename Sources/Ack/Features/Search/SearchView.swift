import SwiftUI

struct SearchView: View {
    @Environment(ShopStore.self) private var shop
    @State private var isShowingFilters = false
    /// Taps on the Search tab while it is already showing.
    @Environment(TabReselection.self) private var reselection

    var body: some View {
        @Bindable var shop = shop
        NavigationStack {
            content
                .navigationTitle("Search")
                .navigationDestination(for: Product.self) { product in
                    ProductDetailView(product: product)
                }
                .searchable(text: $shop.searchText, prompt: "Search the shop")
                .onSubmit(of: .search) {
                    Task { await shop.search() }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        filterButton
                    }
                }
                .sheet(isPresented: $isShowingFilters) {
                    SearchFilterSheet()
                }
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
            ProgressView("Searching the shop")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                    Text(resultLine)
                        .id(TabTop.marker)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #if DEBUG
                    if shop.lastSearchScanNote.isEmpty == false {
                        Text(shop.lastSearchScanNote)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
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

    /// How many products are on screen, in words. When a size filter is on, the line also says how
    /// many products the size was checked against, because that check happens here and not at the
    /// shop.
    private var resultLine: String {
        let count = shop.searchResults.count
        let products = count == 1 ? "1 product" : "\(count) products"
        guard shop.filter.sizes.isEmpty == false else { return products }
        if shop.sizeAnsweredByStore, shop.filter.sizes.count == 1, let size = shop.filter.sizes.first {
            return "\(products) in size \(size). That is every match the shop has."
        }
        if shop.searchedWholeResultSet {
            return "\(products). Size was checked across every result the shop has for these words."
        }
        return "\(products). Size was checked on the first \(shop.searchedProductLimit) products the shop returned, not the whole catalogue."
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

    /// How many filters are narrowing the results, in words rather than as a bare number.
    private var filterSummary: String {
        let count = shop.filter.activeCount
        return count == 1 ? "1 filter is narrowing these results" : "\(count) filters are narrowing these results"
    }
}

/// The filters the PRD names: size, price and availability, plus the order of the results. Nothing
/// here is applied until the shopper asks for the results, so a half-made choice never hides products
/// they were looking at.
struct SearchFilterSheet: View {
    @Environment(ShopStore.self) private var shop
    @Environment(\.dismiss) private var dismiss

    /// The sizes a shopper looks for first. The store's own size lists are wider; the search text is
    /// what reaches the rest.
    private let sizes = ["XS", "S", "M", "L", "XL", "6", "8", "10", "12", "14", "16"]

    private let ranges = [
        PriceRange(minimum: 0, maximum: 150),
        PriceRange(minimum: 150, maximum: 300),
        PriceRange(minimum: 300, maximum: 500),
        PriceRange(minimum: 500)
    ]

    var body: some View {
        @Bindable var shop = shop
        NavigationStack {
            Form {
                Section("Sort") {
                    Picker("Order", selection: $shop.filter.sort) {
                        ForEach(ProductSort.allCases) { sort in
                            Text(sort.title).tag(sort)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Size") {
                    ForEach(sizes, id: \.self) { size in
                        Button {
                            shop.filter.toggleSize(size)
                        } label: {
                            HStack {
                                Text(size)
                                Spacer()
                                if shop.filter.sizes.contains(size) {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(shop.filter.sizes.contains(size) ? .isSelected : [])
                    }
                }

                Section("Price") {
                    ForEach(ranges, id: \.self) { range in
                        Button {
                            shop.filter.priceRange = shop.filter.priceRange == range ? nil : range
                        } label: {
                            HStack {
                                Text(range.title)
                                Spacer()
                                if shop.filter.priceRange == range {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(shop.filter.priceRange == range ? .isSelected : [])
                    }
                }

                Section("Availability") {
                    Toggle("In stock only", isOn: $shop.filter.inStockOnly)
                }

                Section {
                    Button("Clear filters") {
                        shop.filter.clear()
                    }
                    .disabled(shop.filter.isClear)
                }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Show results") {
                        Task { await shop.search() }
                        dismiss()
                    }
                }
            }
        }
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
