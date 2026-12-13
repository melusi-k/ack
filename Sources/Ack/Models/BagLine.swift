import Foundation

/// One product in one size in the bag.
/// `Codable` because the bag is kept on this phone between launches: a shopper who added something
/// and closed the app should find it there when they come back.
struct BagLine: Identifiable, Hashable, Sendable, Codable {
    let product: Product
    let size: String
    var quantity: Int
    /// How many the store said it had of this exact variant when the line was added, when it said.
    /// Nil means the store reported no count, and the line is not capped on a guess.
    var stockLimit: Int?
    /// The Storefront id of the exact variant in this line, kept so the bag can be handed to the
    /// store's checkout as a cart permalink without guessing which variant a size is.
    var variantID: String?

    init(
        product: Product,
        size: String,
        quantity: Int,
        stockLimit: Int? = nil,
        variantID: String? = nil
    ) {
        self.product = product
        self.size = size
        self.quantity = quantity
        self.stockLimit = stockLimit
        self.variantID = variantID
    }

    var id: String { "\(product.id)#\(size)" }

    var lineTotal: Decimal { product.price * Decimal(quantity) }

    /// The most this line may hold, when the store gave a count.
    var quantityLimit: Int? { stockLimit.map { max($0, 0) } }

    /// True when this exact variant cannot be bought any more: the size is gone from what the store
    /// can fulfil, or a product without sizes has no stock at all.
    var isOutOfStock: Bool {
        if product.requiresSize {
            return product.availableSizes.contains(size) == false
        }
        return product.hasStock == false
    }
}
