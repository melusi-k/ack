import SwiftUI

/// The "For You" rows on the home screen.
///
/// The reference app fills these rows from what it knows about the shopper. This app knows one thing
/// about them: what they have saved on this phone. Everything else has no personalisation source, so
/// each row is grounded in a real store collection and says where it came from, instead of dressing a
/// plain collection up as a recommendation.
struct ForYouRow: Identifiable, Hashable, Sendable {
    /// The row's title, as the reference words it.
    let title: String
    /// Where the row's products actually come from. Shown under the title, so the row is not a claim
    /// about the shopper that the app cannot back up.
    let subtitle: String
    /// The store collection the row draws from.
    let collectionHandle: String

    var id: String { collectionHandle }
}

extension ForYouRow {
    /// "We found these styles for you": the store's current online promotion.
    static let styles = ForYouRow(
        title: "We found these styles for you",
        subtitle: "From the store's 40% off selected styles",
        collectionHandle: "promotions-online-only"
    )

    /// "For your little one": the kids department.
    static let littleOne = ForYouRow(
        title: "For your little one",
        subtitle: "From the kids' shop",
        collectionHandle: "kids"
    )

    /// "Must see looks we created for you": a styling collection the store publishes.
    static let looks = ForYouRow(
        title: "Must see looks we created for you",
        subtitle: "Character heritage looks",
        collectionHandle: "character-heritage-looks"
    )

    /// The rows that come from the store, in the reference's order, without the wishlist row, which
    /// depends on what the shopper has saved.
    static let fromTheStore: [ForYouRow] = [styles, littleOne, looks]

    /// The store collection a wishlist row should draw from: the collection most of the saved
    /// products belong to, so "similar to your items" means what it says. Nil when nothing is saved
    /// or when the saved products share no collection the app can name.
    static func wishlistHandle(from saved: [Product]) -> String? {
        var counts: [String: Int] = [:]
        for product in saved {
            for handle in Set(product.collectionHandles) where handle.isEmpty == false {
                counts[handle, default: 0] += 1
            }
        }
        // The handle saved most often wins; ties go to the alphabetically first handle so the row
        // does not change between launches for the same wishlist.
        return counts.max { left, right in
            left.value == right.value ? left.key > right.key : left.value < right.value
        }?.key
    }
}

/// The whole For You block: the three store rows in the reference's order, with the wishlist row in
/// the position the reference puts it.
struct ForYouSection: View {
    let client: any StorefrontClient
    @Environment(WishlistStore.self) private var wishlist

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForYouProductRow(row: .styles, client: client)
            wishlistRow
            ForYouProductRow(row: .littleOne, client: client)
            ForYouProductRow(row: .looks, client: client)
        }
    }

    @ViewBuilder
    private var wishlistRow: some View {
        let saved = wishlist.products
        if let handle = ForYouRow.wishlistHandle(from: saved) {
            ForYouProductRow(
                title: "Similar to your items in wishlist",
                subtitle: "Like the \(saved.count == 1 ? "item" : "items") you saved, from the same part of the shop",
                collectionHandle: handle,
                excluding: Set(saved.map(\.id)),
                emptyMessage: "Nothing else in that part of the shop right now.",
                client: client
            )
        } else {
            ForYouProductRow(
                title: "Similar to your items in wishlist",
                subtitle: "Save something and this row fills with things like it",
                collectionHandle: nil,
                emptyMessage: "Save a product with the heart and this row shows things like it.",
                client: client
            )
        }
    }
}

/// One For You row: a title, the line that says where it came from, a See All link, and the products.
struct ForYouProductRow: View {
    let title: String
    let subtitle: String
    let collectionHandle: String?
    var excluding: Set<String> = []
    var emptyMessage: String?
    let client: any StorefrontClient
    var limit: Int = 8

    @State private var products: [Product] = []
    @State private var hasFailed = false
    /// True once the store has answered, so an empty row can say it is empty instead of waiting.
    @State private var hasLoaded = false

    init(row: ForYouRow, client: any StorefrontClient) {
        self.title = row.title
        self.subtitle = row.subtitle
        self.collectionHandle = row.collectionHandle
        self.client = client
    }

    init(
        title: String,
        subtitle: String,
        collectionHandle: String?,
        excluding: Set<String> = [],
        emptyMessage: String? = nil,
        client: any StorefrontClient
    ) {
        self.title = title
        self.subtitle = subtitle
        self.collectionHandle = collectionHandle
        self.excluding = excluding
        self.emptyMessage = emptyMessage
        self.client = client
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(BrandTokens.Typography.title)
                        .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                    Text(subtitle)
                        .font(BrandTokens.Typography.caption)
                        .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                }

                Spacer(minLength: 12)

                if let collectionHandle {
                    NavigationLink(value: ShopRoute.catalogue(handle: collectionHandle)) {
                        Text("See All")
                            .font(BrandTokens.Typography.caption)
                            .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            if hasFailed || products.isEmpty {
                // One sentence for every empty case: still coming, empty in this row's own words,
                // or failed. Nothing here waits on a spinner the store has already answered.
                Text(placeholder.text)
                    .font(BrandTokens.Typography.caption)
                    .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                    .padding(.horizontal)
                    .accessibilityIdentifier("for-you-row-placeholder")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(products) { product in
                            NavigationLink(value: ShopRoute.product(product)) {
                                HomeProductCard(product: product)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let collectionHandle else {
            hasLoaded = true
            return
        }
        do {
            let page = try await client.products(inCollection: collectionHandle, filter: ProductFilter(), first: limit, after: nil)
            products = page.products.filter { excluding.contains($0.id) == false }
            hasLoaded = true
        } catch is CancellationError {
            // The row left the screen before the store answered. Nothing failed.
            return
        } catch {
            hasFailed = true
            hasLoaded = true
        }
    }

    /// What the row says under its title while it has no cards to draw.
    private var placeholder: ShelfPlaceholder {
        ShelfPlaceholder(
            hasLoaded: hasLoaded,
            hasFailed: hasFailed,
            emptyMessage: emptyMessage ?? "Nothing in this collection right now."
        )
    }
}
