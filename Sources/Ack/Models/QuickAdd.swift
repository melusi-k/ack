import Foundation

/// What a card's quick add can do for one product.
///
/// Quick add never picks a size for the shopper. Where there is a size choice to make it asks, and
/// the only sizes it offers are the ones the store can fulfil right now. Where there is nothing to
/// choose - a product sold in one size, or a product the store lists without sizes at all - it adds
/// straight away. This lives outside the view so the rule is unit tested without a running app.
enum QuickAdd: Equatable {
    /// The store sells this in one size only, so there is nothing to ask.
    case addDirectly(size: String)

    /// The shopper has a size to pick, and these are the ones that can be bought now.
    case chooseSize([String])

    /// Nothing on this product can be bought, so a card offers no add control at all.
    case unavailable

    /// The size recorded for a product the store lists without sizes. The product page uses the
    /// same word when it adds one of these.
    static let oneSize = "One size"

    static func forProduct(_ product: Product) -> QuickAdd {
        guard product.hasStock else { return .unavailable }
        guard product.requiresSize else { return .addDirectly(size: oneSize) }

        let buyable = product.availableSizes
        guard buyable.isEmpty == false else { return .unavailable }

        // One size in the store's own size list means there is no choice to put to the shopper.
        if product.sizes.count == 1, let only = buyable.first {
            return .addDirectly(size: only)
        }
        return .chooseSize(buyable)
    }

    /// What the saved grid offers for a product on the wishlist.
    ///
    /// The list keeps a product the shop no longer has, so the shopper can see what they saved, but
    /// it offers no add for it: a bag line the shop cannot fulfil is not something to hand someone,
    /// and the copy saved on the phone can still say the product is in stock. Everything else is the
    /// same decision a product card makes.
    static func forSaved(_ product: Product, isMissingFromShop: Bool) -> QuickAdd {
        guard isMissingFromShop == false else { return .unavailable }
        return forProduct(product)
    }

    /// True when tapping the card's add control opens a size choice rather than adding.
    var asksForSize: Bool {
        if case .chooseSize = self { return true }
        return false
    }

    /// The sizes that can be bought now, or none when this product has nothing to choose.
    var sizeChoices: [String] {
        if case let .chooseSize(sizes) = self { return sizes }
        return []
    }

    /// One size as the sheet shows it: the size itself, and whether the store can sell it.
    struct Choice: Equatable, Identifiable {
        let size: String
        let isAvailable: Bool

        var id: String { size }
    }

    /// Every size to put to the shopper, in the order a shopper reads them, each saying whether the
    /// store can sell it.
    ///
    /// The sheet lists every size the store knows about rather than only the buyable ones: a size
    /// that is missing from the list says nothing about why it is missing, so a shopper cannot tell
    /// a size that sold out from one the shop never made.
    static func choices(for product: Product) -> [Choice] {
        guard product.requiresSize else { return [] }
        let buyable = Set(product.availableSizes)
        var seen = Set<String>()
        let ordered = SizeOrder.sorted(product.sizes).filter { seen.insert($0).inserted }
        return ordered.map { Choice(size: $0, isAvailable: buyable.contains($0)) }
    }
}
