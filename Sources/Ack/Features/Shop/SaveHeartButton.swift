import SwiftUI

/// The heart: the one control that saves a product to the wishlist, on a product card and on the
/// product page, so it looks and reads the same in both places.
///
/// It sits outside the card's own link on purpose. A button inside a link's label swallows or
/// forwards the tap depending on where it lands, and saving a product must not also open it.
struct SaveHeartButton: View {
    let product: Product

    @Environment(WishlistStore.self) private var wishlist

    var body: some View {
        Button {
            wishlist.toggle(product)
        } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSaved ? AckTheme.accent : Color.primary)
                .padding(7)
                // A surface, not a material: it sits on the store's white product photography,
                // which glass samples and turns pale in dark. The surface token follows the
                // appearance, so the heart stays legible on a photo in both.
                .background(BrandTokens.ColorRole.surface.opacity(0.92), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSaved ? "Remove \(product.title) from your wishlist" : "Add \(product.title) to your wishlist")
        .accessibilityAddTraits(isSaved ? .isSelected : [])
    }

    private var isSaved: Bool { wishlist.contains(product) }
}
