import SwiftUI

/// The saved products: the wishlist grid, on this phone.
///
/// The list is drawn from what was saved, and checked against the shop when it opens: a price that
/// moved is reported beside the price it was saved at, a product the shop no longer has is marked
/// and kept, and a shop that cannot be reached leaves the list as it was with a line saying which
/// prices these are.
struct SavedView: View {
    @Environment(WishlistStore.self) private var wishlist
    /// The bag, so a saved product can be added to it without opening the product page first.
    @Environment(ShopStore.self) private var shop
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let client: any StorefrontClient

    /// The saved product whose size choice is open, if any.
    @State private var quickAddProduct: Product?

    #if DEBUG
    /// The card's frame and the heart's, measured so the capture can say where each one sits.
    @State private var cardFrame: CGRect = .zero
    @State private var heartFrame: CGRect = .zero

    /// True when this launch is the capture that wants the numbers on screen.
    private var showsFrames: Bool {
        ProcessInfo.processInfo.arguments.contains("-captureSavedFrames")
    }

    private var frameReport: String {
        func describe(_ rect: CGRect) -> String {
            "x\(Int(rect.minX)) y\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height))"
        }
        return "card \(describe(cardFrame)) · heart \(describe(heartFrame))"
    }
    #endif

    /// Two columns at standard sizes, one full row per product when text needs the space.
    static let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    private var columns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize ? [GridItem(.flexible())] : Self.columns
    }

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
                    Text(dynamicTypeSize.isAccessibilitySize
                         ? "Saved on this phone only. Deleting the app deletes it."
                         : "On this phone only. Kept here, not on an account, so deleting the app deletes it.")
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

                    #if DEBUG
                    if showsFrames {
                        Text(frameReport)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                            .accessibilityIdentifier("saved-frames")
                    }
                    #endif

                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(wishlist.products) { saved in
                            VStack(alignment: .leading, spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    savedCard(saved)

                                    SaveHeartButton(product: saved)
                                        .padding(8)
                                        .background(
                                            GeometryReader { proxy in
                                                Color.clear.preference(
                                                    key: SavedHeartFrameKey.self,
                                                    value: proxy.frame(in: .named("saved-grid"))
                                                )
                                            }
                                        )
                                }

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

                                // The way back into the bag. The bag's "Save for later" puts a line
                                // here, and until now the only way out of the wishlist was the
                                // product page, so the loop only went one way.
                                let savedProduct = wishlist.current(saved) ?? saved
                                let decision = QuickAdd.forSaved(
                                    savedProduct,
                                    isMissingFromShop: wishlist.isMissingFromShop(saved)
                                )
                                if decision != .unavailable {
                                    QuickAddControl(
                                        product: savedProduct,
                                        decision: decision,
                                        onChooseSize: { quickAddProduct = $0 }
                                    )
                                    .padding(.top, 2)
                                    .accessibilityIdentifier("saved-add-\(saved.id)")
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .coordinateSpace(name: "saved-grid")
        #if DEBUG
        .onPreferenceChange(SavedCardFrameKey.self) { frame in
            cardFrame = frame
        }
        .onPreferenceChange(SavedHeartFrameKey.self) { frame in
            heartFrame = frame
        }
        #endif
        .task { await wishlist.refresh(using: client) }
        .fullScreenCover(item: $quickAddProduct) { product in
            SizeChoiceDialog(
                product: product,
                onPick: { size in
                    shop.add(product, size: size)
                    quickAddProduct = nil
                },
                onCancel: { quickAddProduct = nil }
            )
            .presentationBackground(Color.clear)
        }
        .navigationTitle("Wishlist")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension SavedView {
    /// One saved product: the photo in its own fixed frame with the heart drawn on that frame's
    /// corner, then the title and the price. The photo box holds a 3:4 shape of its own, so it cannot
    /// collapse to whatever the image happens to be and leave the heart floating above it.
    @ViewBuilder
    private func savedCard(_ saved: Product) -> some View {
        let product = wishlist.current(saved) ?? saved
        NavigationLink {
            ProductDetailView(product: product)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                if dynamicTypeSize.isAccessibilitySize {
                    savedPhoto(product)
                        .frame(width: 76, height: 101)
                } else {
                    savedPhoto(product)
                }
                SavedProductLabels(title: product.title, price: Money.zar(product.price))
            }
            .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: SavedCardFrameKey.self,
                        value: proxy.frame(in: .named("saved-grid"))
                    )
                }
            )
        }
        .buttonStyle(.plain)
    }

    /// The photo box: a 3:4 frame with the raised surface behind it, filled by the store's image.
    private func savedPhoto(_ product: Product) -> some View {
        Color.clear
            .aspectRatio(3.0 / 4.0, contentMode: .fit)
            .overlay {
                if let imageURL = product.imageURL {
                    AsyncImage(url: imageURL) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        EmptyView()
                    }
                } else {
                    Image(systemName: "photo")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                }
            }
            .background(BrandTokens.ColorRole.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// The product name and amount stay together, and neither gives up vertical space to the photo.
struct SavedProductLabels: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let price: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            titleLabel
            priceLabel
        }
    }

    var titleLabel: some View {
        Text(title)
            .font(.subheadline.weight(.medium))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
    }

    var priceLabel: some View {
        Text(price)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 1 : nil)
            .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 0.8 : 1)
            .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
    }
}

/// The frames the capture needs to settle where the heart sits, in the grid's own coordinates. These
/// carry no words, so they are harmless in a release build.
private struct SavedCardFrameKey: PreferenceKey {
    static let defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        if value == .zero { value = nextValue() }
    }
}

private struct SavedHeartFrameKey: PreferenceKey {
    static let defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        if value == .zero { value = nextValue() }
    }
}

#Preview {
    NavigationStack {
        SavedView(client: FixtureStorefrontClient())
            .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
            .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
    }
}
