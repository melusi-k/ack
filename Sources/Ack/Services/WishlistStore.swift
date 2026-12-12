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

    func remove(_ product: Product) {
        products.removeAll { $0.id == product.id }
        save()
    }

    private func load() {
        guard
            let data = defaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode([Product].self, from: data)
        else {
            return
        }
        products = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(products) else { return }
        defaults.set(data, forKey: key)
    }
}
