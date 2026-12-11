import Foundation

/// One product in one size in the bag.
struct BagLine: Identifiable, Hashable, Sendable {
    let product: Product
    let size: String
    var quantity: Int

    var id: String { "\(product.id)#\(size)" }

    var lineTotal: Decimal { product.price * Decimal(quantity) }
}
