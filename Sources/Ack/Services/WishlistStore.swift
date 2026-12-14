import Foundation
import Observation

/// The saved products: the wishlist, kept on this phone and nowhere else.
///
/// There is no account to hang a server-side list on, so the list lives in this app's own storage and
/// goes when the app's data goes. That is said on screen rather than implied, because "saved" is a
/// promise and this one has a limit worth knowing before a shopper relies on it.
///
/// A saved product is kept whole, not as an id: the grid has to draw something the moment the tab
/// opens, and the price it shows is the price the shopper saved it at.
@MainActor
@Observable
final class WishlistStore {
    /// Newest first, which is the order the grid shows.
    private(set) var products: [Product] = []

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "saved-products-v1") {
        self.defaults = defaults
        self.key = key
        load()
    }

    var isEmpty: Bool { products.isEmpty }

    var count: Int { products.count }

    func contains(_ product: Product) -> Bool {
        products.contains { $0.id == product.id }
    }

    /// Saves a product, or unsaves it if it is already saved. Returns true when it is now saved, so
    /// the caller can say what happened.
    @discardableResult
    func toggle(_ product: Product) -> Bool {
        if contains(product) {
            remove(product)
            return false
        }
        products.insert(product, at: 0)
        save()
        return true
    }

    /// Saves a product without toggling, for the bag's "save for later": a product already on the
    /// list stays saved rather than being taken off it. Returns false when the list could not be
    /// written, so the caller can keep what it has instead of losing it.
    @discardableResult
    func add(_ product: Product) -> Bool {
        if contains(product) { return true }
        products.insert(product, at: 0)
        return save()
    }

    func remove(_ product: Product) {
        products.removeAll { $0.id == product.id }
        save()
    }

    // MARK: - Keeping the list honest

    /// What the shop answered for the saved products the last time the grid asked, keyed by id.
    /// Empty until the grid has asked, and left empty when the shop could not be reached.
    private(set) var shopAnswer: [String: Product] = [:]

    /// Saved products the shop no longer returns. Marked on the grid and kept: what a shopper saved
    /// is theirs to remove, and a list that quietly loses things is worse than one that says so.
    private(set) var missingIDs: Set<String> = []

    /// What the last refresh had to say, when it could not ask the shop.
    private(set) var refreshNote: String?

    /// True once the grid has asked the shop this launch, so nothing is said before it has.
    private(set) var hasRefreshed = false

    /// Asks the shop what the saved products are now, in one call for the whole list. Nothing is
    /// removed: a product the shop no longer has is marked, and a price that moved is reported
    /// beside the price it was saved at rather than quietly replacing it.
    func refresh(using client: StorefrontClient?) async {
        guard products.isEmpty == false else { return }
        guard let client else {
            refreshNote = "The shop is not connected, so these are the prices from when you saved them."
            hasRefreshed = true
            return
        }
        do {
            let fresh = try await client.products(ids: products.map(\.id))
            shopAnswer = Dictionary(fresh.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            missingIDs = Set(products.map(\.id)).subtracting(shopAnswer.keys)
            refreshNote = nil
        } catch {
            // The shop did not answer. The list keeps what was saved, and says which prices these
            // are, rather than emptying the grid or passing them off as today's.
            shopAnswer = [:]
            missingIDs = []
            refreshNote = "The shop could not be reached, so these are the prices from when you saved them."
        }
        hasRefreshed = true
    }

    /// The product as the shop has it now, when it still has it.
    func current(_ product: Product) -> Product? {
        shopAnswer[product.id]
    }

    /// True when the shop no longer returns this saved product.
    func isMissingFromShop(_ product: Product) -> Bool {
        missingIDs.contains(product.id)
    }

    /// The line that keeps a moved price honest, or nil when the price has not moved or is not known.
    func priceNote(for product: Product) -> String? {
        guard let now = shopAnswer[product.id]?.price, now != product.price else { return nil }
        return "Saved at \(Money.zar(product.price))"
    }

    #if DEBUG
    /// A hook for the capture of a list that has been sitting on a phone: puts the given products in
    /// the list as if they had been saved at those prices, so a shot can show what the grid says
    /// about a price that moved and a product the shop no longer has. Debug builds only.
    func seedForCapture(_ seeded: [Product]) {
        products = seeded
        shopAnswer = [:]
        missingIDs = []
        refreshNote = nil
        hasRefreshed = false
        save()
    }
    #endif

    private func load() {
        guard
            let data = defaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode([Product].self, from: data)
        else {
            return
        }
        products = decoded
    }

    @discardableResult
    private func save() -> Bool {
        guard let data = try? JSONEncoder().encode(products) else { return false }
        defaults.set(data, forKey: key)
        return true
    }
}
