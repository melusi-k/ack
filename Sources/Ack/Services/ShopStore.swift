import Foundation
import Observation

/// App-wide shop state: the catalogue the user can see and the bag they are filling.
@MainActor
@Observable
final class ShopStore {
    private(set) var products: [Product]
    private(set) var bag: [BagLine] = []

    var searchText: String = ""
    var selectedCollection: ProductCollection?

    init(products: [Product] = Product.sampleCatalogue) {
        self.products = products
    }

    /// Products matching the selected collection and the current search text.
    var visibleProducts: [Product] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return products.filter { product in
            let matchesCollection = selectedCollection == nil || product.collection == selectedCollection
            let matchesQuery = query.isEmpty || product.title.localizedCaseInsensitiveContains(query)
            return matchesCollection && matchesQuery
        }
    }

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
