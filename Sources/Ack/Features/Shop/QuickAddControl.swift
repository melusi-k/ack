import SwiftUI

/// The add control on a product card.
///
/// It sits beside the card's link rather than inside it, so adding a product never also opens the
/// product page. A product with a size choice asks the grid to put the sizes to the shopper, one tap
/// to pick; a product with nothing to choose adds straight away. Nothing is offered for a product
/// the store has none of, because the card already says "Out of stock".
struct QuickAddControl: View {
    let product: Product

    /// What this control offers. Nil means it works the decision out from the product, which is what
    /// a product card wants; the saved grid passes its own, because a saved product the shop no
    /// longer has offers no add even when the copy saved on the phone says it is in stock.
    var decision: QuickAdd? = nil

    /// Called when this product needs a size picked. The grid owns that sheet, so it presents once
    /// above the grid rather than from a card that can scroll out of the way.
    var onChooseSize: (Product) -> Void = { _ in }

    @Environment(ShopStore.self) private var shop
    @State private var didAdd = false

    private var quickAdd: QuickAdd { decision ?? QuickAdd.forProduct(product) }

    var body: some View {
        switch quickAdd {
        case .unavailable:
            EmptyView()
        case let .addDirectly(size):
            addButton(action: { add(size: size) })
        case .chooseSize:
            addButton(action: { onChooseSize(product) })
        }
    }

    private func addButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: didAdd ? "checkmark" : "plus")
                    .font(.caption.weight(.bold))
                Text(didAdd ? "Added" : "Add")
                    .font(.footnote.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AckTheme.accent.opacity(didAdd ? 0.18 : 0.12), in: Capsule())
            .foregroundStyle(AckTheme.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(didAdd ? "Added to bag" : "Add \(product.title) to bag")
    }

    private func add(size: String) {
        shop.add(product, size: size)
        withAnimation { didAdd = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            withAnimation { didAdd = false }
        }
    }
}
