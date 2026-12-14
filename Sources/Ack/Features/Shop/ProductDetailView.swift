import SwiftUI

/// The product page: the store's own photography, its description, a size choice that respects
/// what the store can actually fulfil, and stock said in words.
///
/// Adding happens in a bar pinned to the bottom of the page, so the button stays in reach while the
/// shopper reads. The bar is part of the page's safe area, so it never covers the description, and
/// it sits above the tab bar rather than over it.
struct ProductDetailView: View {
    let product: Product

    @Environment(ShopStore.self) private var shop
    /// The way to the bag, when the app has offered one. Optional so a preview or a test that draws
    /// the page on its own still draws it.
    @Environment(TabRouting.self) private var routing: TabRouting?
    /// The product as the shop describes it now. It starts as the copy the list handed over, and the
    /// page asks the shop again when it opens, because a list can be minutes or days old.
    @State private var shown: Product
    @State private var selection: ProductSelection
    @State private var addedToBag = false
    /// What the shop's fresh answer changed, when it changed something the shopper can see.
    @State private var refreshNote: String?

    /// Measured height of the bar pinned to the bottom, so the page can end above it.
    @State private var addBarHeight: CGFloat = 0

    /// Which of the store's photos the gallery is showing.
    @State private var photoIndex = 0

    /// How tall the photo frame is. Capped so a portrait photo does not take the whole screen and
    /// leave the price and the size choice below the fold.
    private static let imageryHeight: CGFloat = 320

    init(product: Product) {
        self.product = product
        _shown = State(initialValue: product)
        _selection = State(initialValue: ProductSelection(product: product))
    }

    var body: some View {
        ScrollViewReader { proxy in
            page(proxy: proxy)
                .task { scrollForCapture(proxy) }
                .task { await selectSizeForCapture() }
                .task { turnToSecondPhotoForCapture() }
                .task { await refreshFromShop() }
                .task { addToBagForCapture() }
        }
    }

    /// A hook for capturing the pinned bar in its ready state on CI: launched with
    /// `-captureSelectFirstSize`, the page chooses the first size the store can fulfil, because a
    /// capture cannot tap a size button. It waits for the page to have a size to choose, since the
    /// page can open before the shop has answered. Debug builds only, and with the argument absent
    /// nothing is chosen for the shopper.
    private func selectSizeForCapture() async {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureSelectFirstSize") else { return }
        for _ in 0..<20 {
            if selection.selectedSize != nil { return }
            if let first = shown.availableSizes.first {
                selection.select(size: first)
                return
            }
            try? await Task.sleep(for: .milliseconds(500))
        }
        #endif
    }

    private func page(proxy: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                imagery

                VStack(alignment: .leading, spacing: 8) {
                    Text(shown.title)
                        .font(.title2.weight(.semibold))
                    HStack(spacing: 8) {
                        Text(Money.zar(shown.price))
                            .font(.title3)
                        if let compareAtPrice = shown.compareAtPrice {
                            Text(Money.zar(compareAtPrice))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .strikethrough()
                        }
                    }
                    Text(selection.stockSummary)
                        .font(.subheadline)
                        .foregroundStyle(selection.isSoldOut ? AckTheme.accent : Color.secondary)
                    if let refreshNote {
                        Text(refreshNote)
                            .font(.footnote)
                            .foregroundStyle(AckTheme.accent)
                            .accessibilityIdentifier("product-refresh-note")
                    }
                }
                .padding(.horizontal)

                let descriptionBlocks = shown.descriptionBlocks
                if descriptionBlocks.isEmpty == false {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(descriptionBlocks.enumerated()), id: \.offset) { _, block in
                            descriptionBlock(block)
                        }
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .id("description")
                }

                if selection.requiresSize {
                    sizePicker
                }
            }
            .padding(.vertical)
        }
        // The bar floats over the page and the page carries its measured height as a bottom inset,
        // so the note under the button cannot be cut off by the screen edge and the end of the page
        // can always be scrolled clear of it.
        .contentMargins(.bottom, BagLayout.bottomContentInset(barHeight: addBarHeight), for: .scrollContent)
        .overlay(alignment: .bottom) {
            addBar(proxy: proxy)
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.size.height
                } action: { height in
                    addBarHeight = height
                }
        }
        // The bar keeps its own background while the page scrolls under it. Without one the title
        // drawn in the bar and the title in the page scroll past each other and read as the same
        // words printed twice, one behind the other.
        .toolbarBackground(BrandTokens.ColorRole.surface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationTitle(shown.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SaveHeartButton(product: product)
            }
        }
    }

    /// A hook for capturing the size row on CI: launched with `-captureScrollSizes`, the page
    /// scrolls to the size choice once it has drawn. `-captureScrollDescription` scrolls to the
    /// description instead, which is what shows the pinned bar and the text above it at once.
    /// Debug builds only, and with the argument absent nothing moves.
    private func scrollForCapture(_ proxy: ScrollViewProxy) {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let anchor: String?
        if arguments.contains("-captureScrollSizes") {
            anchor = "sizes"
        } else if arguments.contains("-captureScrollDescription") {
            anchor = "description"
        } else {
            anchor = nil
        }
        guard let anchor else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            withAnimation { proxy.scrollTo(anchor, anchor: .top) }
        }
        #endif
    }

    /// Asks the shop what this product is now, once the page opens. A list can be minutes or days
    /// old: the size a shopper picked from it may have sold out, and the price may have moved. The
    /// page keeps the copy it was handed if the shop cannot answer, and says what changed when it can.
    private func refreshFromShop() async {
        guard let fresh = await shop.freshProduct(id: product.id), fresh != shown else { return }
        let chosen = selection.selectedSize
        let wasAvailable = chosen.map { shown.availableSizes.contains($0) } ?? true
        let previousPrice = shown.price

        shown = fresh
        selection = ProductSelection(product: fresh, selectedSize: chosen)

        if let chosen, wasAvailable, fresh.availableSizes.contains(chosen) == false {
            refreshNote = "Size \(chosen) has just sold out, so it is no longer chosen."
        } else if fresh.price != previousPrice {
            refreshNote = "The price is now \(Money.zar(fresh.price))."
        }
    }

    /// A hook for capturing the bar after an add on CI: launched with `-captureAddToBag`, the page
    /// adds the size it chose once it has drawn, because a capture cannot tap. Debug builds only.
    private func addToBagForCapture() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureAddToBag") else { return }
        guard selection.canAddToBag else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            addToBag()
        }
        #endif
    }

    /// A hook for capturing a later photo on CI: launched with `-captureSecondPhoto`, the gallery
    /// turns to the store's second photo once it has drawn, because a capture cannot swipe. Debug
    /// builds only, and with the argument absent the first photo stays on screen.
    private func turnToSecondPhotoForCapture() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureSecondPhoto") else { return }
        guard shown.photoURLs.count > 1 else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            withAnimation { photoIndex = 1 }
        }
        #endif
    }

    /// The store's photography, paged through in the store's own order, each photo shown whole.
    ///
    /// A photo fits inside a raised frame rather than filling it: a shoe cropped to fill a tall frame
    /// is cut off at both edges and cannot be recognised, which is worse than the bands a fit leaves.
    /// The frame is capped in height so
