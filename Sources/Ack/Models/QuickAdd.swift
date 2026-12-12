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

    /// True when tapping the card's add control opens a size choice rather than adding.
    var asksForSize: Bool {
        if case .chooseSize = self { return true }
        return false
    }

    /// The sizes to put to the shopper, or none when this product has nothing to choose.
    var sizeChoices: [String] {
        if case let .chooseSize(sizes) = self { return sizes }
        return []
    }
}
