import SwiftUI

/// The saved products: the wishlist grid, on this phone.
///
/// The list is drawn from what was saved, and checked against the shop when it opens: a price that
/// moved is reported beside the price it was saved at, a product the shop no longer has is marked
/// and kept, and a shop that cannot be reached leaves the list as it was with a line saying which
/// prices these are.
struct SavedView: View {
    @Environment(WishlistStore.self) private var wishlist
    let client: any StorefrontClient

    /// The grid's column rule: a minimum so a card is readable and a maximum so one saved product is
    /// a card the same size as any other, rather than one full-width banner.
    static let columns = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 16)]
    private var columns: [GridItem] { Self.columns }

    var body: some View {
        ScrollView {
            if wishlist.isEmpty {
                ContentUnavailableView(
                    "Nothing on your wishlist yet",
                    systemImage: "heart",
                    description: Text("Tap the heart on a product to keep it here. Your wishlist stays on this phone only.")
                )
                .padding(.top, 48)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("On this phone only. Kept here, not on an account, so deleting the app deletes it.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    if let note = wishlist.refreshNote {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                            .accessibilityIdentifier("saved-refresh-note")
                    }

                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(wishlist.products) { saved in
                            VStack(alignment: .leading, spacing: 6) {
                                NavigationLink {
                                    ProductDetailView(product: wishlist.current(saved) ?? saved)
                                } label: {
                                    // The heart is drawn on the card itself, so it sits on the photo's
                                    // top corner whatever size the grid gives the card.
                                    ProductCard(product: wishlist.current(saved) ?? saved)
                                        .overlay(alignment: .topTrailing) {
                                            SaveHeartButton(product: saved)
                                                .padding(8)
                                        }
                                }
                                .buttonStyle(.plain)

                                if wishlist.isMissingFromShop(saved) {
                                    Text("No longer in the shop")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .accessibilityIdentifier("saved-missing-\(saved.id)")
                                } else if let priceNote = wishlist.priceNote(for: saved) {
                                    Text(priceNote)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .accessibilityIdentifier("saved-price-note-\(saved.id)")
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .task { await wishlist.refresh(using: client) }
        .navigationTitle("Wishlist")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SavedView(client: FixtureStorefrontClient())
            .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
    }
}
