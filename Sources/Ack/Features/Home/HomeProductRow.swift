import SwiftUI

/// A heading, a See All link and a row of products: the shape every product row on the home screen
/// takes, including A-List Styles.
struct HomeProductRow: View {
    let heading: String
    let collectionHandle: String?
    let client: any StorefrontClient
    var limit: Int = 8

    @State private var products: [Product] = []
    @State private var hasFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(heading)
                    .font(BrandTokens.Typography.title)
                    .foregroundStyle(BrandTokens.ColorRole.textPrimary)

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

            if hasFailed {
                Text("These products could not be loaded.")
                    .font(BrandTokens.Typography.caption)
                    .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                    .padding(.horizontal)
            } else if products.isEmpty {
                ProgressView()
                    .padding(.horizontal)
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
            hasFailed = true
            return
        }
        // One retry: the home screen asks the store for several rows at once, and a row that loses
        // that race should say so only after a second try rather than on the first refusal.
        for attempt in 0..<2 {
            do {
                products = try await client.products(inCollection: collectionHandle, first: limit, after: nil).products
                hasFailed = false
                return
            } catch {
                if attempt == 0 {
                    try? await Task.sleep(for: .seconds(1))
                    continue
                }
                hasFailed = true
            }
        }
    }
}

/// One product in a row: the picture, the name, and the price with the old price struck through when
/// the store marks the product down.
struct HomeProductCard: View {
    let product: Product

    private var display: HomePrice.Display {
        HomePrice.display(price: product.price, compareAt: product.compareAtPrice)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: product.imageURL) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    BrandTokens.ColorRole.surfaceRaised
                }
            }
            .frame(width: 132, height: 176)
            .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.medium))

            Text(product.title)
                .font(BrandTokens.Typography.caption)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            HStack(spacing: 6) {
                Text(display.price)
                    .font(BrandTokens.Typography.caption.weight(.semibold))
                    .foregroundStyle(display.isReduced ? BrandTokens.ColorRole.sale : BrandTokens.ColorRole.textPrimary)

                if let wasPrice = display.wasPrice {
                    Text(wasPrice)
                        .font(BrandTokens.Typography.caption)
                        .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                        .strikethrough()
                }
            }
        }
        .frame(width: 132, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(display.accessibilityLabel(for: product.title))
    }
}
