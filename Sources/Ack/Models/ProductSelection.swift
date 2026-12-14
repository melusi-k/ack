import Foundation

/// What the shopper has chosen on a product page, and what the store's stock allows.
///
/// This lives outside the view so the rules the product page promises - an unavailable size cannot
/// be chosen, a product with no stocked variant cannot be added, low stock is said in words - are
/// unit tested without a running app.
struct ProductSelection: Equatable {
    /// At or below this many left, the page names the number instead of just saying in stock.
    static let lowStockThreshold = 5

    let product: Product
    private(set) var selectedSize: String?

    init(product: Product, selectedSize: String? = nil) {
        self.product = product
        // A size the store cannot fulfil is never carried in as a selection, however it arrived.
        self.selectedSize = selectedSize.flatMap { size in
            product.availableSizes.contains(size) ? size : nil
        }
    }

    /// Every size the product comes in, in the order a shopper reads them. One the store has none
    /// of is still shown, not hidden.
    var sizes: [String] { SizeOrder.sorted(product.sizes) }

    var requiresSize: Bool { product.requiresSize }

    /// Sizes shown but not selectable, because the store has none left in them, in the same order
    /// they are drawn.
    var unavailableSizes: [String] {
        sizes.filter { product.availableSizes.contains($0) == false }
    }

    /// The variant behind the chosen size, when the store sent variant detail.
    var selectedVariant: ProductVariant? {
        guard let selectedSize else { return nil }
        return product.variants.first { $0.size == selectedSize }
    }

    /// True when nothing on the product can be bought right now.
    var isSoldOut: Bool { product.hasStock == false }

    /// True only when the choice is complete and the store can fulfil it.
    var canAddToBag: Bool {
        guard isSoldOut == false else { return false }
        return requiresSize ? selectedSize != nil : true
    }

    /// Chooses a size. An unavailable size is refused and the previous choice is left alone.
    @discardableResult
    mutating func select(size: String) -> Bool {
        guard product.availableSizes.contains(size) else { return false }
        selectedSize = size
        return true
    }

    mutating func clearSize() {
        selectedSize = nil
    }

    /// Stock in words, never colour alone. A small remaining count is named when the store sent one.
    var stockSummary: String {
        if isSoldOut { return "Out of stock" }
        if let variant = selectedVariant, variant.isAvailable == false { return "Out of stock in this size" }
        if let remaining = remainingCount, remaining <= Self.lowStockThreshold {
            return remaining == 1 ? "Low stock, 1 left" : "Low stock, \(remaining) left"
        }
        return "In stock"
    }

    /// How many are left: the chosen size when one is chosen, otherwise every buyable size added up.
    /// Nil when the store reported no counts, in which case the page does not invent one.
    private var remainingCount: Int? {
        if let quantity = selectedVariant?.quantityAvailable { return quantity }
        let counts = product.variants.filter(\.isAvailable).compactMap(\.quantityAvailable)
        guard counts.isEmpty == false else { return nil }
        return counts.reduce(0, +)
    }
}
