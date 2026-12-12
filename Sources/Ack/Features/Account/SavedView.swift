import SwiftUI

/// The saved products: the wishlist grid, on this phone.
struct SavedView: View {
    @Environment(WishlistStore.self) private var wishlist

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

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

                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(wishlist.products) { product in
                            ZStack(alignment: .topTrailing) {
                                NavigationLink {
                                    ProductDetailView(product: product)
                                } label: {
                                    ProductCard(product: product)
                                }
                                .buttonStyle(.plain)

                                SaveHeartButton(product: product)
                                    .padding(8)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .navigationTitle("Wishlist")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SavedView()
            .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
    }
}
