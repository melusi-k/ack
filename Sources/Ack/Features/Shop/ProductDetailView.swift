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
    /// The reader's text size, so the size chips can widen instead of wrapping inside a chip that
    /// is too narrow for the label at that size.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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

                // At an accessibility text size the pinned bar carries only the button, so the line
                // that says what the button will do lives here, where it can be read by scrolling.
                if dynamicTypeSize.isAccessibilitySize, let note = addBarNote {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .accessibilityIdentifier("add-bar-note")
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
    /// The frame is capped in height so the title and price sit on screen with the photo instead of a
    /// full screen of picture and nothing else. A product with more than one photo gets the page dots
    /// the store's own gallery shows, and swipes between them.
    private var imagery: some View {
        let photos = shown.photoURLs

        return ZStack {
            BrandTokens.ColorRole.photoMat

            if photos.isEmpty {
                noImageNote
            } else {
                TabView(selection: $photoIndex) {
                    ForEach(Array(photos.enumerated()), id: \.offset) { index, url in
                        photo(url)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .always : .never))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.imageryHeight)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(photos.count > 1
            ? "Product photo \(photoIndex + 1) of \(photos.count)"
            : "Product photo")
    }

    /// One photo of the product, fitted into the frame rather than cropped to fill it.
    private func photo(_ url: URL) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
            case .failure:
                noImageNote
            case .empty:
                // The frame already carries the raised surface, so a photo that is still coming
                // leaves it showing. A spinner here reads as a page that is stuck, and the product's
                // words are already on screen beside it.
                Color.clear
            @unknown default:
                noImageNote
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// One piece of the description, drawn at the break the store put in it: a heading is set apart
    /// from the words around it, a list item carries its own dot, and a paragraph is its own block.
    @ViewBuilder
    private func descriptionBlock(_ block: ProductDescriptionBlock) -> some View {
        switch block {
        case .heading(let text):
            Text(text)
                .font(.headline)
                .foregroundStyle(.primary)
        case .paragraph(let text):
            Text(text)
        case .bullet(let text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\u{2022}")
                    .accessibilityHidden(true)
                Text(text)
            }
        }
    }

    private var noImageNote: some View {
        Text("No image from the store")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Size")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 150 : 64), spacing: 8)], spacing: 8) {
                ForEach(selection.sizes, id: \.self) { size in
                    sizeButton(size)
                }
            }

            if selection.unavailableSizes.isEmpty == false {
                Text("Unavailable: \(selection.unavailableSizes.joined(separator: ", "))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            #if DEBUG
            // A capture launch photographs this line, so a shot of the sizes says what the store
            // sent and what the page did with it. Debug builds only.
            if ProcessInfo.processInfo.arguments.contains("-captureSizeChooser") {
                Text("Capture note: store order \(shown.sizes.joined(separator: ", ")) · shown \(selection.sizes.joined(separator: ", ")) · available \(shown.availableSizes.joined(separator: ", "))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("capture-size-note")
            }
            #endif
        }
        .padding(.horizontal)
        .id("sizes")
    }

    private func sizeButton(_ size: String) -> some View {
        let isAvailable = selection.unavailableSizes.contains(size) == false
        let isSelected = selection.selectedSize == size
        let strikesThrough = SizeTileStyle.strikesThrough(isAvailable: isAvailable, dynamicTypeSize: dynamicTypeSize)
        let saysSoldOut = SizeTileStyle.saysSoldOut(isAvailable: isAvailable, dynamicTypeSize: dynamicTypeSize)

        return Button {
            // A size the store cannot sell is drawn, and reads, but does not select. The tap is
            // ignored here rather than the button being disabled: a disabled control is dimmed
            // until its label stops reading, and the label has to read.
            guard isAvailable else { return }
            selection.select(size: size)
            addedToBag = false
        } label: {
            VStack(spacing: 2) {
                Text(size)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .multilineTextAlignment(.center)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(0.9)
                    .strikethrough(strikesThrough)
                    // A size the store cannot sell keeps a readable weight: the strike-through says it
                    // is sold out, and the words stay legible so the shopper can still read which size.
                    .foregroundStyle(isAvailable ? BrandTokens.ColorRole.textPrimary : BrandTokens.ColorRole.textSecondary)
                if saysSoldOut {
                    // At an accessibility text size a strike through a muted label reads as damage
                    // rather than as sold out, so the words carry the state and the strike is gone.
                    Text("Sold out")
                        .font(.caption2)
                        .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                        .accessibilityIdentifier("size-sold-out")
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? AckTheme.accent.opacity(0.15) : BrandTokens.ColorRole.surfaceRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? AckTheme.accent : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isAvailable ? "Size \(size)" : "Size \(size), unavailable")
        .accessibilityHint(isAvailable ? "" : "This size is sold out.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The bar pinned to the bottom of the page. It says what the button will do before it is
    /// pressed: a size still to choose, a product the store has none of, or a bag to add to.
    private func addBar(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                if selection.canAddToBag {
                    addToBag()
                } else {
                    withAnimation { proxy.scrollTo("sizes", anchor: .center) }
                }
            } label: {
                HStack(spacing: 8) {
                    if selection.isSoldOut {
                        Image(systemName: "xmark.circle")
                    } else if addedToBag {
                        Image(systemName: "checkmark")
                    } else {
                        Image(systemName: "bag.badge.plus")
                    }
                    Text(addBarTitle)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selection.isSoldOut)
            .accessibilityHint(selection.isSoldOut ? "Every size is out of stock, so this product cannot be added to the bag." : "")
            .accessibilityIdentifier("add-to-bag")

            if let note = addBarNote, dynamicTypeSize.isAccessibilitySize == false {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // What was added is in the bag, so the way there is offered rather than left to the
            // shopper to find: the bag is a tab, and nothing on this page says which one.
            if addedToBag, routing != nil {
                Button("View bag") {
                    routing?.show(.bag)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("view-bag")
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(BrandTokens.ColorRole.surface)
        .overlay(alignment: .top) { Divider() }
    }

    private var addBarTitle: String {
        if selection.isSoldOut { return "Out of stock" }
        if selection.requiresSize, selection.selectedSize == nil { return "Choose a size" }
        return addedToBag ? "Added to bag" : "Add to bag"
    }

    private var addBarNote: String? {
        if selection.isSoldOut {
            return "Every size is out of stock, so this product cannot be added to the bag."
        }
        if selection.requiresSize, selection.selectedSize == nil {
            return "Choose a size to add this product to the bag."
        }
        if addedToBag {
            let items = shop.bagCount
            let count = items == 1 ? "1 item" : "\(items) items"
            if let size = selection.selectedSize {
                return "Size \(size) is in your bag. Your bag has \(count)."
            }
            return "This product is in your bag. Your bag has \(count)."
        }
        if let size = selection.selectedSize {
            return "Adding size \(size)."
        }
        return nil
    }

    private func addToBag() {
        guard selection.canAddToBag else { return }
        shop.add(product, size: selection.selectedSize ?? QuickAdd.oneSize)
        addedToBag = true
    }
}


/// How a size the store cannot sell is drawn.
///
/// A strike-through is the quickest way to say "not this one" at the sizes the shop is normally read
/// at. At an accessibility text size the same strike over a muted label reads as damage: the words
/// are large enough that the line crosses them, and the shopper has to squint to read a size that is
/// still worth knowing. There the strike goes and the words say "Sold out" instead.
enum SizeTileStyle {
    static func strikesThrough(isAvailable: Bool, dynamicTypeSize: DynamicTypeSize) -> Bool {
        isAvailable == false && dynamicTypeSize.isAccessibilitySize == false
    }

    static func saysSoldOut(isAvailable: Bool, dynamicTypeSize: DynamicTypeSize) -> Bool {
        isAvailable == false && dynamicTypeSize.isAccessibilitySize
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(product: Product.fixtureCatalogue[0])
            .environment(ShopStore())
    }
}
