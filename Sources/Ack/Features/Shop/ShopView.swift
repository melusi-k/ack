import SwiftUI

struct ShopView: View {
    /// The department this screen was opened on, if it was opened from a department. Nil shows the
    /// whole shop.
    let initialDepartmentHandle: String?
    /// The curated shop this screen was opened from, if it was opened from one. Nil means it came
    /// from a department, a subcategory, or the whole shop.
    let initialRule: ShopRule?

    @Environment(ShopStore.self) private var shop

    init(initialDepartmentHandle: String? = nil, initialRule: ShopRule? = nil) {
        self.initialDepartmentHandle = initialDepartmentHandle
        self.initialRule = initialRule
    }
    @State private var openedInitialDepartment = false

    /// The product whose sizes quick add is asking the shopper to pick. The sheet lives here, once
    /// above the grid, so a card scrolling out of view cannot take it with it.
    @State private var quickAddProduct: Product?
    /// The catalogue's own filter sheet. It is only offered where the store can apply the filter: a
    /// collection, not the whole shop.
    @State private var isShowingFilters = false
    /// Taps on the Shop tab while it is already showing.
    @Environment(TabReselection.self) private var reselection
    #if DEBUG
    /// Whether a capture launch has already narrowed the grid, so it is narrowed once.
    @State private var appliedCaptureFilter = false
    #endif

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

    var body: some View {
        @Bindable var bindableShop = shop
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                departmentRow
                    .id(TabTop.marker)
                if let department = shop.selectedDepartment {
                    subcategoryRow(for: department)
                }
                if shop.canFilterCatalogue == false {
                    // The filter button is only on screen where the store can apply a filter. Saying so
                    // here is the difference between a shop that cannot be narrowed and a shop that
                    // looks like it forgot the button.
                    Text("Filters open with a department: choose one above to narrow by size, price and stock.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .accessibilityIdentifier("catalogue-filters-hint")
                }
                #if DEBUG
                // The capture workflow photographs this line, so an empty grid in a screenshot says
                // what the app asked the store for and what came back.
                if CaptureNotes.isOn, shop.captureCatalogueNote.isEmpty == false {
                    Text("Capture note: \(shop.captureCatalogueNote)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .accessibilityIdentifier("capture-catalogue-note")
                }
                #endif
                catalogueContent
            }
            .padding(.vertical, 8)
        }
        .navigationTitle(shop.screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if shop.canFilterCatalogue {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingFilters = true
                    } label: {
                        Label(
                            shop.catalogueFilter.activeCount == 0
                                ? "Filters"
                                : "Filters (\(shop.catalogueFilter.activeCount))",
                            systemImage: shop.catalogueFilter.activeCount == 0
                                ? "line.3.horizontal.decrease.circle"
                                : "line.3.horizontal.decrease.circle.fill"
                        )
                    }
                    .accessibilityIdentifier("catalogue-filters")
                }
            }
        }
        .sheet(isPresented: $isShowingFilters) {
            FilterSheet(
                filter: $bindableShop.catalogueFilter,
                subject: "products",
                sizes: FilterSizes.options(for: shop.products, including: shop.catalogueFilter.sizes)
            ) {
                await shop.loadCatalogue()
            }
        }
        .task {
            guard openedInitialDepartment == false else { return }
            openedInitialDepartment = true
            if let initialRule {
                await shop.openRule(initialRule)
                #if DEBUG
                await applyCatalogueFilterForCapture()
                #endif
                return
            }
            guard let handle = initialDepartmentHandle else { return }
            if let department = ShopNavigation.department(for: handle) {
                await shop.selectDepartment(department)
            } else {
                // A store collection that is not one of the app's departments, such as the new
                // arrivals the home notice points at. Open it as the collection the store made,
                // instead of falling back to the whole shop under a pill that promised otherwise.
                await shop.selectCollection(handle)
            }
            #if DEBUG
            await applyCatalogueFilterForCapture()
            #endif
        }
        .refreshable { await shop.loadCatalogue() }
        .onChange(of: reselection.count(for: .shop)) { _, _ in
            withAnimation { proxy.scrollTo(TabTop.marker, anchor: .top) }
        }
        }
    }

    #if DEBUG
    /// The capture hook for the catalogue's own filter: launched with `-captureCatalogueFilter`, the
    /// screen narrows itself the way the filter sheet does, so a screenshot shows a narrowed grid
    /// rather than a claim that one is possible. It runs after the department has opened, because
    /// opening one clears the filter by design, and a filter set before that point would be gone.
    private func applyCatalogueFilterForCapture() async {
        guard
            appliedCaptureFilter == false,
            ProcessInfo.processInfo.arguments.contains("-captureCatalogueFilter"),
            shop.canFilterCatalogue,
            shop.catalogueFilter.isClear,
            let size = Self.captureSize(from: shop.products)
        else {
            return
        }
        appliedCaptureFilter = true
        shop.catalogueFilter.toggleSize(size)
        await shop.loadCatalogue()
    }

    /// The size a capture should narrow by: the size most of the products on screen offer, so the
    /// narrowed grid has something in it. A size with stock behind it comes first, because the shop
    /// can answer it; a grid that carries no variant availability still lists its sizes, and those are
    /// the only ones the screen has to go on.
    static func captureSize(from products: [Product]) -> String? {
        var counts = sizeCounts(products, onlyStocked: true)
        if counts.isEmpty {
            counts = sizeCounts(products, onlyStocked: false)
        }
        var chosen: (size: String, count: Int)?
        for (size, count) in counts {
            guard let current = chosen else {
                chosen = (size, count)
                continue
            }
            // The commonest size wins; between equals the one that sorts first, so the same catalogue
            // always photographs the same way.
            if count > current.count || (count == current.count && size < current.size) {
                chosen = (size, count)
            }
        }
        return chosen?.size
    }

    /// How many products offer each size, counting a size once per product.
    private static func sizeCounts(_ products: [Product], onlyStocked: Bool) -> [String: Int] {
        var counts: [String: Int] = [:]
        for product in products {
            var sizes: Set<String> = []
            for variant in product.variants {
                if onlyStocked, variant.isAvailable == false { continue }
                if let size = variant.size { sizes.insert(size) }
            }
            if onlyStocked == false, sizes.isEmpty {
                sizes = Set(product.sizes)
            }
            for size in sizes {
                counts[size, default: 0] += 1
            }
        }
        return counts
    }

    #endif

    @ViewBuilder
    private var catalogueContent: some View {
        if shop.products.isEmpty, case .loading = shop.catalogueState {
            // A sentence rather than a spinner: the shopper should be able to read what is happening
            // while the shop answers, in the same voice as the empty and failed states below.
            Text("Getting the shop's products…")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 48)
                .padding(.horizontal)
                .accessibilityIdentifier("shop-loading-note")
        } else if shop.products.isEmpty, case .failed(let message) = shop.catalogueState {
            failureView(message)
        } else if case .collectionUnavailable = shop.catalogueState {
            ContentUnavailableView(
                "This collection is not in the app's shop channel",
                systemImage: "shippingbox",
                description: Text("The shop has it, but it is not published to the channel this app reads, so its products cannot be shown here.")
            )
            .padding(.top, 48)
        } else if shop.visibleProducts.isEmpty, shop.activeRule != nil {
            // A shop is a rule over the catalogue, so an empty shop is the rule answering, not a
            // broken screen. Say that plainly instead of showing a failed load.
            ContentUnavailableView(
                "Nothing in this shop right now",
                systemImage: "tag.slash",
                description: Text("This shop is a rule over the catalogue and nothing matches it today. Try another shop or a department.")
            )
            .padding(.top, 48)
        } else if shop.visibleProducts.isEmpty {
            ContentUnavailableView(
                "Nothing to show",
                systemImage: "square.grid.2x2",
                description: Text("Try another collection or clear your search.")
            )
            .padding(.top, 48)
        } else {
            grid
        }
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 16) {
            if shop.isSampleCatalogue {
                Text("Sample catalogue. Connect the store to see live products, prices and stock.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }


            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(shop.visibleProducts) { product in
                    VStack(alignment: .leading, spacing: 8) {
                        // The heart sits beside the link, not inside it: saving a product must not
                        // also open the product page.
                        ZStack(alignment: .topTrailing) {
                            NavigationLink(value: ShopRoute.product(product)) {
                                ProductCard(product: product)
                            }
                            .buttonStyle(.plain)

                            SaveHeartButton(product: product)
                                .padding(8)
                        }

                        // Quick add is beside the link for the same reason: adding a product must
                        // not also open its page.
                        QuickAddControl(product: product) { chosen in
                            quickAddProduct = chosen
                        }
                        .padding(.leading, 2)
                    }
                }
            }
            .padding(.horizontal)

            if shop.canLoadMore {
                Button("Load more") {
                    Task { await shop.loadNextPage() }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
        // The size choice draws its own surface over the whole screen, so the grid cannot read
        // through the sizes and the tab bar cannot be tapped past a choice that is still open.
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
        .task { await openSizeChoiceForCapture() }
    }

    /// A hook for capturing the size choice on CI: launched with `-captureQuickAddSize`, the grid
    /// opens the choice for the first product that has one, because a capture cannot tap a card.
    /// Debug builds only, and with the argument absent nothing opens on its own.
    @MainActor
    private func openSizeChoiceForCapture() async {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureQuickAddSize") else { return }
        let prefersMixed = ProcessInfo.processInfo.arguments.contains("-captureQuickAddSizeMixed")
        for _ in 0..<25 {
            if let product = shop.visibleProducts.first(where: { candidate in
                guard QuickAdd.forProduct(candidate).asksForSize else { return false }
                guard prefersMixed else { return true }
                // A product the store has some sizes of and not others, so the shot shows a size the
                // store cannot sell beside the ones it can.
                return candidate.availableSizes.isEmpty == false
                    && candidate.availableSizes.count < candidate.sizes.count
            }) {
                try? await Task.sleep(for: .seconds(2))
                quickAddProduct = product
                return
            }
            try? await Task.sleep(for: .seconds(1))
        }
        #endif
    }

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "The shop did not load",
                systemImage: "wifi.exclamationmark",
                description: Text(message)
            )
            Button("Try again") {
                Task { await shop.loadCatalogue() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.top, 48)
    }

    /// The departments, in the site's own order, from the site's own nav. This row is always on
    /// screen so switching department is one tap from anywhere in the shop.
    private var departmentRow: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    chip(title: "All", isSelected: shop.selectedDepartment == nil) {
                        Task { await shop.selectDepartment(nil) }
                    }
                    .id(Self.allPillID)

                    ForEach(ShopNavigation.departments) { department in
                        chip(
                            title: department.title,
                            isSelected: shop.selectedDepartment?.handle == department.handle
                        ) {
                            Task { await shop.selectDepartment(department) }
                        }
                        .id(department.handle)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            .overlay(alignment: .trailing) { edgeFade }
            .onChange(of: shop.selectedDepartment?.handle) { _, handle in
                guard let handle else {
                    withAnimation { proxy.scrollTo(Self.allPillID, anchor: .leading) }
                    return
                }
                withAnimation { proxy.scrollTo(handle, anchor: .center) }
            }
        }
    }

    /// The selected department's subcategories, in the site's order, from their real handles. Only on
    /// screen while a department is open, indented and a size smaller so it reads as belonging to the
    /// row above it.
    private func subcategoryRow(for department: ShopDepartment) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    smallChip(
                        title: "All \(department.title)",
                        isSelected: shop.selectedCollectionHandle == nil
                    ) {
                        Task { await shop.selectCollection(nil) }
                    }
                    .id(Self.allSubcategoryPillID)

                    ForEach(department.subcategories) { subcategory in
                        smallChip(
                            title: subcategory.title,
                            isSelected: shop.selectedCollectionHandle == subcategory.handle
                        ) {
                            Task { await shop.selectCollection(subcategory.handle) }
                        }
                        .id(subcategory.handle)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            .overlay(alignment: .trailing) { edgeFade }
            .padding(.leading, 8)
            .onChange(of: shop.selectedCollectionHandle) { _, handle in
                guard let handle else {
                    withAnimation { proxy.scrollTo(Self.allSubcategoryPillID, anchor: .leading) }
                    return
                }
                withAnimation { proxy.scrollTo(handle, anchor: .center) }
            }
        }
    }

    /// A row that scrolls past the right edge should look like it continues.
    private var edgeFade: some View {
        LinearGradient(
            colors: [BrandTokens.ColorRole.surface.opacity(0), BrandTokens.ColorRole.surface],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: 24)
        .allowsHitTesting(false)
    }

    private static let allPillID = "shop-pill-all"
    private static let allSubcategoryPillID = "shop-pill-all-subcategory"

    private func chip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AckTheme.accent : Color(uiColor: .secondarySystemBackground), in: Capsule())
                .foregroundStyle(isSelected ? BrandTokens.Palette.onAccent : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func smallChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.medium))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(isSelected ? AckTheme.accent : Color(uiColor: .secondarySystemBackground), in: Capsule())
                .foregroundStyle(isSelected ? BrandTokens.Palette.onAccent : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ProductCard: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // A raised surface behind the store's photography, the same treatment as the product
            // page, so a photo of any shape fills the tile without bands. The store's own shots are
            // on white, so the frame shows only while a photo loads or when there is none, and it
            // follows the appearance with the rest of the page.
            BrandTokens.ColorRole.surfaceRaised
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
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)

            Text(product.title)
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            Text(Money.zar(product.price))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if product.hasStock == false {
                Text("Out of stock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ShopView(initialDepartmentHandle: nil)
            .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
    }
}
