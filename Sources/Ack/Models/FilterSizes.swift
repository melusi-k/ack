import Foundation

/// The sizes a filter sheet offers.
///
/// The store does not sell one size vocabulary. A dress is XS to XL, a baby product is 3-6M, a kids'
/// product is 7-8 YRS and a shoe is a shoe size, and the sheet used to offer only the adult clothing
/// list, so a shopper inside Baby, Kids, CUBE or Shoes could not narrow by a size they could see on
/// the products in front of them.
///
/// The sizes come from the products on the screen, which is the only vocabulary the app can be sure
/// the store answers: offering a size no product carries would be a filter that empties the grid.
/// The standard list is kept as well, so a screen that has not loaded a product yet still offers
/// something to narrow by, and a size the shopper has already chosen stays on the sheet after the
/// results have narrowed to it.
enum FilterSizes {
    /// The sizes the sheet offers before the shopper has loaded any product: the adult clothing sizes
    /// the store's own size lists are widest in.
    static let standard = ["XS", "S", "M", "L", "XL", "6", "8", "10", "12", "14", "16"]

    /// The sizes to offer for these products, in the order a shopper reads them.
    ///
    /// - Parameters:
    ///   - products: the products the screen is showing.
    ///   - chosen: the sizes the shopper has already picked, kept on the sheet even when the narrowed
    ///     results no longer carry them, so a filter can be seen and removed where it was set.
    static func options(for products: [Product], including chosen: Set<String> = []) -> [String] {
        var seen = Set(standard)
        var offered = standard
        for size in chosen.sorted() {
            append(size, to: &offered, seen: &seen)
        }
        for product in products {
            for size in sizes(of: product) {
                append(size, to: &offered, seen: &seen)
            }
        }
        return SizeOrder.sorted(offered)
    }

    /// Every size a product offers: its own size list, and the sizes that only reach the app as
    /// variants, so a product whose size list is empty is not left out of the sheet.
    private static func sizes(of product: Product) -> [String] {
        var result = product.sizes
        for variant in product.variants {
            if let size = variant.size {
                result.append(size)
            }
        }
        return result
    }

    private static func append(_ size: String, to offered: inout [String], seen: inout Set<String>) {
        let trimmed = size.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }
        if seen.insert(trimmed).inserted {
            offered.append(trimmed)
        }
    }
}
