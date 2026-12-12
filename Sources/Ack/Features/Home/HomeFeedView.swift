import SwiftUI

/// The home screen: a vertical feed of blocks from a `HomeContentSource`.
///
/// The view does not know whether the blocks were captured from the site or read from the shop's
/// `home_block` metaobject. It draws what the source returns, and says plainly when the source
/// fails instead of showing an empty screen that looks like a shop with nothing in it.
///
/// Colour, type and shape come from `BrandTokens`: the palette, type scale and radii read from
/// the live storefront. Nothing here names a colour literal.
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
        VStack(spacing: 0) {
            HomeHeaderView()
            content
        }
        .task { await load() }
        .refreshable { await load() }
    }

    @ViewBuilder
    private var content: some View {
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
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 28) {
                            ForEach(blocks) { block in
                                blockView(block)
                                    .id(block.id)
                            }
                        }
                        .padding(.vertical, 16)
                    }
                    .background(BrandTokens.ColorRole.surface)
                    .task { scrollForCapture(proxy, blocks: blocks) }
                }
            }
        }
    }

    /// A hook for capturing a block on CI: launched with `-captureHomeBlock <position>`, the feed
    /// scrolls to that block once it has drawn, so a block below the fold can be photographed.
    /// Debug builds only, and with the argument absent nothing moves.
    private func scrollForCapture(_ proxy: ScrollViewProxy, blocks: [HomeBlock]) {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard
            let index = arguments.firstIndex(of: "-captureHomeBlock"),
            arguments.count > index + 1,
            let position = Int(arguments[index + 1]),
            let block = blocks.first(where: { $0.position == position })
        else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            withAnimation { proxy.scrollTo(block.id, anchor: .top) }
        }
        #endif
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

    /// What shape the artwork turned out to be. A desktop strip is not drawn: at phone width its
    /// words would be a few points tall, so the block says its heading in words instead of showing
    /// a sliver of picture.
    @State private var shape: BannerShape = .unknown

    /// The width the block is drawn at, measured on the block itself. The artwork's own width is
    /// not a safe measure: a strip draws nothing, so a width taken from it would feed back into
    /// the choice and flip it.
    @State private var width: CGFloat = 0

    /// The picture for this width: the store's phone artwork when the block has one and the space
    /// is narrow, otherwise the desktop artwork.
    private var artworkURL: URL? {
        BannerArtwork.url(desktop: block.imageURL, mobile: block.mobileImageURL, width: width)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            BannerImage(url: artworkURL) { shape = $0 }
                .accessibilityLabel(block.heading)
            // The heading stands in whenever the artwork is not drawn: a strip is too small to read,
            // and artwork that has not loaded must never leave a bare link.
            if shape != .banner || artworkURL == nil {
                Text(block.heading)
                    .font(BrandTokens.Typography.title)
                    .foregroundStyle(BrandTokens.ColorRole.textPrimary)
            }
            if let link = block.linkURL {
                if let route = ShopRoute.route(for: link) {
                    NavigationLink(value: route) {
                        Text("Shop now")
                            .font(BrandTokens.Typography.label)
                            .foregroundStyle(BrandTokens.ColorRole.accent)
                    }
                    .buttonStyle(.plain)
                } else {
                    Link(destination: link) {
                        Text("Shop now")
                            .font(BrandTokens.Typography.label)
                            .foregroundStyle(BrandTokens.ColorRole.accent)
                    }
                }
            }
        }
        .padding(.horizontal)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            width = newWidth
        }
    }
}

/// An image, a heading and a destination.
private struct HomePromoBlock: View {
    let block: HomeBlock

    /// The width the block is drawn at, as in the hero above.
    @State private var width: CGFloat = 0

    private var artworkURL: URL? {
        BannerArtwork.url(desktop: block.imageURL, mobile: block.mobileImageURL, width: width)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            BannerImage(url: artworkURL)
                .accessibilityHidden(true)
            Text(block.heading)
                .font(BrandTokens.Typography.title)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
            if let link = block.linkURL {
                if let route = ShopRoute.route(for: link) {
                    NavigationLink(value: route) {
                        Text("Shop the edit")
                            .font(BrandTokens.Typography.label)
                            .foregroundStyle(BrandTokens.ColorRole.accent)
                    }
                    .buttonStyle(.plain)
                } else {
                    Link(destination: link) {
                        Text("Shop the edit")
                            .font(BrandTokens.Typography.label)
                            .foregroundStyle(BrandTokens.ColorRole.accent)
                    }
                }
            }
        }
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            width = newWidth
        }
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
                .font(BrandTokens.Typography.title)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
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
                                HomeProductTile(product: product)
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
                .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.medium))
                .accessibilityHidden(true)
            Text(product.title)
                .font(BrandTokens.Typography.caption)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                .lineLimit(2)
            Text(Money.zar(product.price))
                .font(BrandTokens.Typography.caption.weight(.semibold))
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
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
                .font(BrandTokens.Typography.title)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(block.tiles) { tile in
                        NavigationLink(value: ShopRoute.catalogue(handle: tile.collectionHandle)) {
                            VStack(spacing: 8) {
                                RemoteImage(url: tile.imageURL)
                                    .frame(width: 96, height: 120)
                                    .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.medium))
                                    .accessibilityHidden(true)
                                Text(tile.title)
                                    .font(BrandTokens.Typography.caption.weight(.medium))
                                    .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(width: 96)
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.plain)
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
                Color.white
                    .overlay(Image(systemName: "photo").foregroundStyle(BrandTokens.ColorRole.textSecondary))
            case .empty:
                Color.white
            @unknown default:
                Color.white
            }
        }
        .clipped()
    }
}
