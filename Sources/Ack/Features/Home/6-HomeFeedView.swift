import SwiftUI

/// The home screen: a vertical feed of blocks from a `HomeContentSource`.
///
/// The view does not know whether the blocks were captured from the site or read from the shop's
/// `home_block` metaobject. It draws what the source returns, and says plainly when the source
/// fails instead of showing an empty screen that looks like a shop with nothing in it.
///
/// Colour comes from the system for now; when the brand tokens land (`BrandTokens`), the roles
/// replace `.primary`, `.secondary` and `.background` without changing the layout.
struct HomeFeedView: View {
    let source: any HomeContentSource
    let client: any StorefrontClient

    @State private var phase: Phase = .loading

    private enum Phase {
        case loading
        case loaded([HomeBlock])
        case failed
    }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                ContentUnavailableView(
                    "The home screen could not be loaded",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Pull down to try again.")
                )
            case .loaded(let blocks) where blocks.isEmpty:
                ContentUnavailableView(
                    "Nothing to show yet",
                    systemImage: "square.grid.2x2"
                )
            case .loaded(let blocks):
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 28) {
                        ForEach(blocks) { block in
                            blockView(block)
                        }
                    }
                    .padding(.vertical, 16)
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    @ViewBuilder
    private func blockView(_ block: HomeBlock) -> some View {
        switch block.kind {
        case .hero:
            HomeHeroBlock(block: block)
        case .promo:
            HomePromoBlock(block: block)
        case .carousel:
            HomeCarouselBlock(block: block, client: client)
        case .categoryStrip:
            HomeCategoryStrip(block: block)
        }
    }

    private func load() async {
        do {
            phase = .loaded(try await source.blocks())
        } catch {
            phase = .failed
        }
    }
}

/// A full-width banner. The artwork carries the words, so the heading is the accessible label
/// rather than a second line of text over the picture.
private struct HomeHeroBlock: View {
    let block: HomeBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImage(url: block.imageURL)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityLabel(block.heading)
            if let link = block.linkURL {
                Link(destination: link) {
                    Text("Shop now")
                        .font(.subheadline.weight(.medium))
                }
            }
        }
        .padding(.horizontal)
    }
}

/// An image, a heading and a destination.
private struct HomePromoBlock: View {
    let block: HomeBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RemoteImage(url: block.imageURL)
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            Text(block.heading)
                .font(.title2.weight(.bold))
            if let link = block.linkURL {
                Link(destination: link) {
                    Text("Shop the edit")
                        .font(.subheadline.weight(.medium))
                }
            }
        }
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
    }
}

/// A heading and a horizontal strip of products read from one collection.
private struct HomeCarouselBlock: View {
    let block: HomeBlock
    let client: any StorefrontClient

    @State private var products: [Product] = []
    @State private var hasFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(block.heading)
                .font(.title2.weight(.bold))
                .padding(.horizontal)

            if hasFailed {
                Text("These products could not be loaded.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            } else if products.isEmpty {
                ProgressView()
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(products) { product in
                            HomeProductTile(product: product)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let handle = block.collectionHandle else {
            hasFailed = true
            return
        }
        do {
            products = try await client.products(inCollection: handle, first: 8, after: nil).products
        } catch {
            hasFailed = true
        }
    }
}

private struct HomeProductTile: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RemoteImage(url: product.imageURL)
                .frame(width: 140, height: 186)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            Text(product.title)
                .font(.footnote)
                .lineLimit(2)
            Text(Money.zar(product.price))
                .font(.footnote.weight(.semibold))
        }
        .frame(width: 140, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(product.title), \(Money.zar(product.price))")
    }
}

/// A row of collections, each a picture and a name.
private struct HomeCategoryStrip: View {
    let block: HomeBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(block.heading)
                .font(.title2.weight(.bold))
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(block.tiles) { tile in
                        VStack(spacing: 8) {
                            RemoteImage(url: tile.imageURL)
                                .frame(width: 96, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .accessibilityHidden(true)
                            Text(tile.title)
                                .font(.caption.weight(.medium))
                                .multilineTextAlignment(.center)
                        }
                        .frame(width: 96)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

/// An image that says so when it cannot load, rather than leaving a hole.
private struct RemoteImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                Rectangle()
                    .fill(.quaternary)
                    .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
            case .empty:
                Rectangle().fill(.quaternary)
            @unknown default:
                Rectangle().fill(.quaternary)
            }
        }
        .clipped()
    }
}
