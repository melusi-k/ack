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
        /// The store has no such collection in the channel this app reads. Distinct from a
        /// collection that exists and holds nothing, which is `.loaded` with an empty grid.
        case collectionUnavailable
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
    /// The department the shopper is in, from the site's own nav. Nil is the whole shop.
    private(set) var selectedDepartment: ShopDepartment?
    /// The subcategory inside the selected department, by store handle. Nil is the whole department.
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

    /// What the catalogue screen calls itself: the department when one is open, the shop otherwise.
    var screenTitle: String { selectedDepartment?.title ?? "Ackermans" }

    /// The collection the grid is asking the store for: the subcategory when one is chosen, otherwise
    /// the department, otherwise the whole shop.
    private var queryHandle: String? { selectedCollectionHandle ?? selectedDepartment?.handle }

    /// The selected department, for code that thinks in the collections the app models.
    var selectedCollection: ProductCollection? {
        get { selectedCollectionHandle.flatMap(ProductCollection.init(rawValue:)) }
        set { selectedCollectionHandle = newValue?.rawValue }
    }

    /// Products matching the selected collection and the current search text.
    var visibleProducts: [Product] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return products.filter { product in
            let matchesCollection = selectedCollectionHandle.map { handle in
                product.collectionHandles.contains(handle)
            } ?? true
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
            // The pill row comes from the site's own nav (ShopNavigation), so the app no longer asks
            // the store for a collection list it would only throw away.
            let page = try await client.products(
                inCollection: queryHandle,
                first: Self.pageSize,
                after: nil
            )
            products = page.products
            nextCursor = page.hasNextPage ? page.endCursor : nil
            catalogueState = page.collectionMissing ? .collectionUnavailable : .loaded
        } catch {
            nextCursor = nil
            catalogueState = .failed(Self.message(for: error))
        }
    }

    func loadNextPage() async {
        guard let client, let cursor = nextCursor else { return }
        do {
            let page = try await client.products(
                inCollection: queryHandle,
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

    /// Opens a department from the pill row. Any subcategory filter belongs to the department it was
    /// chosen in, so it is cleared rather than carried across.
    func selectDepartment(_ department: ShopDepartment?) async {
        guard department?.handle != selectedDepartment?.handle else { return }
        selectedDepartment = department
        selectedCollectionHandle = nil
        await loadCatalogue()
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
