import Foundation
import Observation

/// App-wide shop state: the catalogue the user can see and the bag they are filling.
@MainActor
@Observable
final class ShopStore {
    /// What the catalogue screen should say about the load it is showing.
    enum CatalogueState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    static let pageSize = 12

    private(set) var products: [Product]
    private(set) var collections: [StorefrontCollection]
    private(set) var bag: [BagLine] = []
    private(set) var catalogueState: CatalogueState = .idle

    /// True when what is on screen is the bundled sample rather than the live store.
    let isSampleCatalogue: Bool

    var searchText: String = ""
    private(set) var selectedCollectionHandle: String?

    private let client: StorefrontClient?
    private var nextCursor: String?

    init(
        client: StorefrontClient? = nil,
        products: [Product] = Product.fixtureCatalogue,
        collections: [StorefrontCollection] = StorefrontCollection.builtIn,
        isSampleCatalogue: Bool = false
    ) {
        self.client = client
        self.products = products
        self.collections = collections
        self.isSampleCatalogue = isSampleCatalogue
    }

    /// The selected department, for code that thinks in the collections the app models.
    var selectedCollection: ProductCollection? {
        get { selectedCollectionHandle.flatMap(ProductCollection.init(rawValue:)) }
        set { selectedCollectionHandle = newValue?.rawValue }
    }

    /// Products matching the selected collection and the current search text.
    var visibleProducts: [Product] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return products.filter { product in
            let matchesCollection = selectedCollectionHandle == nil
                || product.collection.rawValue == selectedCollectionHandle
            let matchesQuery = query.isEmpty || product.title.localizedCaseInsensitiveContains(query)
            return matchesCollection && matchesQuery
        }
    }

    /// True when the store has another page of products to ask for.
    var canLoadMore: Bool { nextCursor != nil }

    // MARK: - Catalogue

    func loadCatalogue() async {
        guard let client else {
            catalogueState = .loaded
            return
        }

        catalogueState = .loading
        do {
            let loadedCollections = try await client.collections(first: 20)
            if loadedCollections.isEmpty == false {
                collections = loadedCollections
            }
            let page = try await client.products(
                inCollection: selectedCollectionHandle,
                first: Self.pageSize,
                after: nil
            )
            products = page.products
            nextCursor = page.hasNextPage ? page.endCursor : nil
            catalogueState = .loaded
        } catch {
            nextCursor = nil
            catalogueState = .failed(Self.message(for: error))
        }
    }

    func loadNextPage() async {
        guard let client, let cursor = nextCursor else { return }
        do {
            let page = try await client.products(
                inCollection: selectedCollectionHandle,
                first: Self.pageSize,
                after: cursor
            )
            append(page.products)
            nextCursor = page.hasNextPage ? page.endCursor : nil
        } catch {
            nextCursor = nil
            catalogueState = .failed(Self.message(for: error))
        }
    }

    func selectCollection(_ handle: String?) async {
        guard handle != selectedCollectionHandle else { return }
        selectedCollectionHandle = handle
        await loadCatalogue()
    }

    private func append(_ incoming: [Product]) {
        let known = Set(products.map(\.id))
        products.append(contentsOf: incoming.filter { known.contains($0.id) == false })
    }

    /// A sentence for the shopper, not an error code.
    static func message(for error: Error) -> String {
        guard let storefrontError = error as? StorefrontError else {
            return "Something went wrong loading the shop."
        }
        switch storefrontError {
        case .notConfigured:
            return "The shop is not connected yet."
        case .transport:
            return "The shop could not be reached. Check your connection and try again."
        case .decoding:
            return "The shop sent something this app could not read."
        }
    }

    // MARK: - Search

    private(set) var searchResults: [Product] = []
    private(set) var searchState: CatalogueState = .idle
    private var searchCursor: String?

    /// What the shopper has narrowed the results to, and how they want them ordered.
    var filter = ProductFilter.none
    var sortOrder: ProductSort = .relevance

    /// Results for the current query, narrowed by the filter and ordered by the chosen sort.
    var filteredSearchResults: [Product] {
        sortOrder.sorted(searchResults.filter { filter.matches($0) })
    }

    var canLoadMoreSearchResults: Bool { searchCursor != nil }

    /// The sizes a shopper can filter by, taken from what is actually on screen.
    var filterableSizes: [String] {
        let sizes = Set((searchResults + products).flatMap(\.sizes))
        return sizes.sorted { $0.compare($1, options: .numeric) == .orderedAscending }
    }

    func search() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let client else {
            searchResults = query.isEmpty
                ? []
                : products.filter { $0.title.localizedCaseInsensitiveContains(query) }
            searchState = .loaded
            return
        }

        searchState = .loading
        do {
            let page = try await client.products(matching: query, first: Self.pageSize, after: nil)
            searchResults = page.products
            searchCursor = page.hasNextPage ? page.endCursor : nil
            searchState = .loaded
        } catch {
            searchResults = []
            searchCursor = nil
            searchState = .failed(Self.message(for: error))
        }
    }

    func loadMoreSearchResults() async {
        guard let client, let cursor = searchCursor else { return }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let page = try await client.products(matching: query, first: Self.pageSize, after: cursor)
            let known = Set(searchResults.map(\.id))
            searchResults.append(contentsOf: page.products.filter { known.contains($0.id) == false })
            searchCursor = page.hasNextPage ? page.endCursor : nil
        } catch {
            searchCursor = nil
            searchState = .failed(Self.message(for: error))
        }
    }

    func clearFilter() {
        filter = .none
    }

    // MARK: - Bag

    var bagCount: Int {
        bag.reduce(0) { $0 + $1.quantity }
    }

    var bagTotal: Decimal {
        bag.reduce(Decimal.zero) { $0 + $1.lineTotal }
    }

    var isBagEmpty: Bool { bag.isEmpty }

    func replaceCatalogue(_ products: [Product]) {
        self.products = products
    }

    func add(_ product: Product, size: String) {
        if let index = bag.firstIndex(where: { $0.product.id == product.id && $0.size == size }) {
            bag[index].quantity += 1
        } else {
            bag.append(BagLine(product: product, size: size, quantity: 1))
        }
    }

    func setQuantity(_ quantity: Int, for lineID: BagLine.ID) {
        guard let index = bag.firstIndex(where: { $0.id == lineID }) else { return }
        if quantity <= 0 {
            bag.remove(at: index)
        } else {
            bag[index].quantity = quantity
        }
    }

    func remove(lineIDs: Set<BagLine.ID>) {
        bag.removeAll { lineIDs.contains($0.id) }
    }

    func quantity(of product: Product, size: String) -> Int {
        bag.first { $0.product.id == product.id && $0.size == size }?.quantity ?? 0
    }
}
