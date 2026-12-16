import SwiftUI

/// The four tabs, as values, so the selected tab can be set from code as well as by a tap.
enum ShopTab: Hashable, CaseIterable {
    case shop
    case search
    case bag
    case account

    /// What the bar writes under the icon.
    var title: String {
        switch self {
        case .shop: "Shop"
        case .search: "Search"
        case .bag: "Bag"
        case .account: "Account"
        }
    }

    /// The same symbols the system bar used.
    var symbol: String {
        switch self {
        case .shop: "square.grid.2x2.fill"
        case .search: "magnifyingglass"
        case .bag: "bag.fill"
        case .account: "person.crop.circle"
        }
    }
}

struct ContentView: View {
    /// The storefront the home screen reads its carousels from. The app builds it once and hands
    /// the same one to the shop store, so both see the same shop.
    let client: any StorefrontClient

    @Environment(ShopStore.self) private var shop
    @Environment(WishlistStore.self) private var wishlist

    /// Where the shop is: the Shop tab's stack and whether the drawer is open. A capture launch
    /// opens a screen through the same model a tap uses.
    @State private var navigation = ShopNavigationModel()
    /// Which tab is on screen. Held here so a capture launch can open the Account tab without a tap.
    @State private var selectedTab: ShopTab = .shop
    /// Taps on the tab that is already showing, so its list can scroll back to the top.
    @State private var reselection = TabReselection()
    /// The way a screen inside a tab asks for another tab, such as the product page offering the bag.
    @State private var routing = TabRouting()

    #if DEBUG
    @State private var isCapturingBag = false
    @State private var isAuditingPills = false
    @State private var appliedCaptureDepartment = false
    @State private var appliedCaptureDrawer = false
    @State private var appliedCaptureSaved = false
    #endif

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Shop", systemImage: "square.grid.2x2.fill", value: ShopTab.shop) {
                NavigationStack(path: Bindable(navigation).path) {
                    HomeFeedView(
                        source: Self.homeContent,
                        client: client,
                        openSearch: { selectedTab = .search },
                        notice: Self.homeNotice
                    )
                        .navigationDestination(for: ShopRoute.self) { route in
                            switch route {
                            case .catalogue(let handle):
                                ShopView(initialDepartmentHandle: handle)
                            case .shop(let rule):
                                ShopView(initialRule: rule)
                            case .product(let product):
                                ProductDetailView(product: product)
                            }
                        }
                        .navigationDestination(for: HomeRoute.self) { route in
                            switch route {
                            case .forYou:
                                ForYouView(client: client)
                            }
                        }
                }
                .toolbar(.hidden, for: .tabBar)
            }
            Tab("Search", systemImage: "magnifyingglass", value: ShopTab.search) {
                SearchView()
                    .toolbar(.hidden, for: .tabBar)
            }
            Tab("Bag", systemImage: "bag.fill", value: ShopTab.bag) {
                BagView()
                    .toolbar(.hidden, for: .tabBar)
            }
            Tab("Account", systemImage: "person.crop.circle", value: ShopTab.account) {
                AccountView(client: client)
                    .toolbar(.hidden, for: .tabBar)
            }
        }
        // The system bar is hidden in each tab above; this is the app's own, so it carries the
        // app's surface and colours instead of glass.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AckTabBar(selection: $selectedTab, bagCount: shop.bagCount) { tab in
                reselection.reselect(tab)
            }
        }
        .environment(navigation)
        .onAppear { routing.connect { selectedTab = $0 } }
        .sheet(isPresented: Bindable(navigation).isDrawerPresented) {
            ShopDrawer(navigation: navigation)
        }
        #if DEBUG
        .fullScreenCover(item: captureProduct) { product in
            NavigationStack {
                ProductDetailView(product: product)
            }
        }
        .fullScreenCover(isPresented: $isCapturingBag) {
            BagView()
        }
        .fullScreenCover(isPresented: $isAuditingPills) {
            PillAuditView(lines: shop.pillAuditLines)
        }
        .task { await openTabForCapture() }
        .task { openProductForUITest() }
        .task { await runSubsetCheckForCapture() }
        .task { await seedBagForCapture() }
        .task { await seedBagForUITest() }
        .task { await seedSearchTextForCapture() }
        .task { await openDrawerForCapture() }
        .task { await seedSavedForCapture() }
        .task { await openDepartmentForCapture() }
        .task { await auditPillsForCapture() }
        #endif
        // Last in the chain, so the capture covers above inherit it as well.
        .environment(reselection)
        .environment(routing)
    }

    /// The home screen's blocks. The capture that ships with the app answers today; swapping in
    /// `MetaobjectHomeContentSource` is the one-line change when the shop publishes the definition.
    /// The notice the home screen floats, in the shopper's own words. The words are given, not
    /// written here, and the tap opens the store's own new arrivals collection.
    private static let homeNotice = HomeNotice(
        message: "New season styles are in",
        collectionHandle: HomeTab.newArrivals.collectionHandle ?? "new-arrivals"
    )

    private static let homeContent: any HomeContentSource = { () -> any HomeContentSource in
        do {
            return try CapturedHomeContentSource.bundled()
        } catch {
            return MissingHomeContentSource()
        }
    }()

    #if DEBUG
    /// A hook for capturing a screen on CI: launched with `-captureProduct <handle>`, the app opens
    /// that product's page as soon as the catalogue holds it. Debug builds only, and with the
    /// argument absent nothing changes.
    /// A hook for the bag's UI test: launched with `-uiTestBag`, the app fills the bag with fixed
    /// lines, the last of them a product the shop no longer has, and opens the bag. Nothing here
    /// asks the store, so the bag the test asserts on is the bag that exists when the window
    /// appears and the test needs no waiting. Debug builds only.
    private func seedBagForUITest() async {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestBag") else { return }

        shop.emptyBagForCapture()
        for index in 0..<4 {
            let size = ["S", "M", "L", "XL"][index]
            let product = Product(
                id: "gid://shopify/Product/9000000000000\(index)",
                handle: "ui-test-line-\(index)",
                title: "UI Test Line \(index + 1)",
                collection: .kids,
                price: 199.99,
                sizes: [size],
                variants: [
                    ProductVariant(
                        id: "gid://shopify/ProductVariant/9000000000000\(index)",
                        size: size,
                        isAvailable: true,
                        quantityAvailable: 5
                    )
                ]
            )
            shop.seedBagLineForCapture(product: product, size: size, quantity: 1)
        }

        let gone = Product(
            id: "gid://shopify/Product/99999999999999",
            handle: "fleece-hoodie-navy",
            title: "Fleece Hoodie Navy",
            collection: .kids,
            price: 249.99,
            sizes: ["M"],
            variants: [
                ProductVariant(
                    id: "gid://shopify/ProductVariant/99999999999998",
                    size: "M",
                    isAvailable: true,
                    quantityAvailable: 4
                )
            ]
        )
        shop.seedBagLineForCapture(product: gone, size: "M", quantity: 1)
        shop.markMissingForCapture(gone.id)

        isCapturingBag = true
    }

    /// A hook for capturing the bag on CI: launched with `-captureBag`, the app fills the bag with
    /// one line capped by the stock the store reports and one line whose size has sold out, then
    /// opens the bag. Debug builds only, and with the argument absent nothing happens.
    private func seedBagForCapture() async {
        guard ProcessInfo.processInfo.arguments.contains("-captureBag") else { return }

        // A capture of the end of the bag starts from an empty bag, so the shot is the short bag this
        // launch seeds and not one an earlier launch on the same simulator left behind.
        if ProcessInfo.processInfo.arguments.contains("-captureBagEnd") {
            shop.emptyBagForCapture()
        }

        // Wait for the store's own catalogue: the sample products have no store variant ids, so a
        // bag filled from them cannot be handed to a checkout and would prove nothing.
        func isFromTheStore(_ product: Product) -> Bool {
            product.variants.contains { CartPermalink.numericVariantID($0.id) != nil }
        }

        var attempts = 0
        while shop.products.contains(where: isFromTheStore) == false && attempts < 30 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }
        let storeProducts = shop.products.filter(isFromTheStore)

        // A bag with two lines of the same product in different sizes, which is the case a shopper
        // hits when they buy two sizes to try: each line carries the same photo and its own size.
        if
            ProcessInfo.processInfo.arguments.contains("-captureBagTwoSizes"),
            let product = storeProducts.first(where: { $0.availableSizes.count >= 2 })
        {
            for size in product.availableSizes.prefix(2) {
                shop.add(product, size: size)
            }
            isCapturingBag = true
            return
        }

        // A capture of the end of the bag wants a short bag: one line the shop no longer has, so the
        // row and its price sit on screen with the checkout bar they have to clear.
        let shortBag = ProcessInfo.processInfo.arguments.contains("-captureBagEnd")

        if
            shortBag == false,
            let capped = storeProducts.first(where: { product in
                product.variants.contains { variant in
                    guard let count = variant.quantityAvailable else { return false }
                    return count > 0 && count <= 3
                }
            }),
            let size = capped.variants.first(where: { variant in
                guard let count = variant.quantityAvailable else { return false }
                return count > 0 && count <= 3
            })?.size
        {
            for _ in 0..<5 { shop.add(capped, size: size) }
        }

        // A sold-out line belongs in the bag capture, where it shows the stock wording. A checkout
        // capture needs a bag the store will accept, so the sold-out line is left out when the
        // sheet is what is being captured.
        if
            shortBag == false,
            ProcessInfo.processInfo.arguments.contains("-captureCheckout") == false,
            let soldOut = storeProducts.first(where: {
                $0.sizes.isEmpty == false && $0.availableSizes.count < $0.sizes.count
            }),
            let size = soldOut.sizes.first(where: { soldOut.availableSizes.contains($0) == false })
        {
            shop.seedBagLineForCapture(product: soldOut, size: size, quantity: 1)
        }

        // A line whose product the shop no longer has, for the capture of a refreshed bag: the next
        // launch asks the shop about it and is told there is nothing there. Debug builds only.
        if ProcessInfo.processInfo.arguments.contains("-captureBagMissing") {
            let gone = Product(
                id: "gid://shopify/Product/99999999999999",
                handle: "fleece-hoodie-navy",
                title: "Fleece Hoodie Navy",
                collection: .kids,
                price: 249.99,
                sizes: ["M"],
                variants: [
                    ProductVariant(
                        id: "gid://shopify/ProductVariant/99999999999998",
                        size: "M",
                        isAvailable: true,
                        quantityAvailable: 4
                    )
                ]
            )
            shop.seedBagLineForCapture(product: gone, size: "M", quantity: 1)
        }

        isCapturingBag = true
    }

    /// A hook for the UI test that walks the add-to-bag flow inside the app's own tabs: launched with
    /// `-uiTestShopProduct`, the Shop tab opens a product from the sample catalogue, so the way to the
    /// bag the page offers is the real tab selection rather than a screen drawn on its own. Debug
    /// builds only, and with the argument absent nothing moves.
    private func openProductForUITest() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-uiTestShopProduct") else { return }
        guard let product = shop.products.first ?? Product.fixtureCatalogue.first else { return }
        selectedTab = .shop
        navigation.path.append(ShopRoute.product(product))
        #endif
    }

    /// A hook for capturing a tab that has no argument of its own: launched with
    /// `-captureTab search` (with `-captureSearchText <words>` to run a search first) or
    /// `-captureTab account`, the app opens that tab as a tap would. Debug builds only.
    private func openTabForCapture() async {
        guard let tab = ProcessInfo.processInfo.captureTab else { return }
        switch tab {
        case "shop":
            selectedTab = .shop
        case "search":
            selectedTab = .search
            if let size = ProcessInfo.processInfo.captureSize {
                // A capture of the size filter: the size is chosen before the search runs, the way a
                // shopper picks it from the filter sheet. Debug builds only.
                shop.filter.toggleSize(size)
            }
            if let category = ProcessInfo.processInfo.captureSearchCategory {
                shop.filter.collectionHandle = category
            }
            if let words = ProcessInfo.processInfo.captureSearchText {
                shop.searchText = words
                await shop.search()
            }
        case "bag":
            selectedTab = .bag
        case "account":
            selectedTab = .account
        default:
            break
        }
    }

    /// A hook for capturing the live comparison between a plain search and a size search:
    /// launched with `-captureSubsetCheck <words>:<size>`, the app runs both against the shop and
    /// writes the counts and the overlap into the note under the results. Debug builds only.
    private func runSubsetCheckForCapture() async {
        guard
            let index = ProcessInfo.processInfo.arguments.firstIndex(of: "-captureSubsetCheck"),
            ProcessInfo.processInfo.arguments.index(after: index) < ProcessInfo.processInfo.arguments.endIndex
        else {
            return
        }
        let argument = ProcessInfo.processInfo.arguments[ProcessInfo.processInfo.arguments.index(after: index)]
        let parts = argument.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return }
        await shop.runSubsetCheckForCapture(words: parts[0], size: parts[1])
    }

    /// A hook for capturing what a leftover search does to the catalogue: launched with
    /// `-captureSearchText <words>`, the app puts those words in the search field before any
    /// department opens. Debug builds only.
    private func seedSearchTextForCapture() {
        guard let index = ProcessInfo.processInfo.arguments.firstIndex(of: "-captureSearchText"),
              ProcessInfo.processInfo.arguments.index(after: index) < ProcessInfo.processInfo.arguments.endIndex
        else {
            return
        }
        shop.searchText = ProcessInfo.processInfo.arguments[ProcessInfo.processInfo.arguments.index(after: index)]
    }

    /// A hook for capturing the drawer on CI: launched with `-captureDrawer`, the app opens the shop
    /// drawer over the home screen. Debug builds only, and with the argument absent nothing happens.
    private func openDrawerForCapture() async {
        guard
            appliedCaptureDrawer == false,
            ProcessInfo.processInfo.capturesDrawer
        else {
            return
        }
        appliedCaptureDrawer = true
        // The header draws first, then the feed's first images; opening the sheet in the same
        // breath as launch fights the first layout pass on a cold simulator.
        try? await Task.sleep(for: .seconds(8))
        navigation.isDrawerPresented = true
    }

    /// A hook for capturing the Account tab on CI: launched with `-captureSaved`, the app saves the
    /// first few products the store has pictures for and opens the Account tab. With
    /// `-captureSavedGrid` as well it opens the Saved grid itself. Debug builds only, and with the
    /// arguments absent nothing happens.
    private func seedSavedForCapture() async {
        guard
            appliedCaptureSaved == false,
            ProcessInfo.processInfo.capturesSaved || ProcessInfo.processInfo.capturesWishlist
        else {
            return
        }
        appliedCaptureSaved = true

        // The catalogue starts as the bundled sample, and the sample carries no pictures. Ask the
        // store for the real first page, which is what a saved grid should show.
        await shop.loadCatalogue()

        var attempts = 0
        while shop.products.contains(where: { $0.imageURL != nil }) == false && attempts < 15 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }

        for product in shop.products.filter({ $0.imageURL != nil }).prefix(4) where wishlist.contains(product) == false {
            wishlist.toggle(product)
        }

        // `-captureWishlist` fills the wishlist and stays on the Shop tab, so the home screen's
        // wishlist row can be photographed; `-captureSaved` opens the Account tab as well.
        if ProcessInfo.processInfo.capturesSaved {
            selectedTab = .account
        }
    }

    /// A hook for capturing the catalogue on CI: launched with `-captureDepartment <handle>`, the
    /// app opens that collection's catalogue. Debug builds only, and with the argument absent
    /// nothing happens.
    /// A hook for capturing the pill audit on CI: launched with `-capturePillAudit`, the app asks the
    /// store about every handle the pill row uses and then shows every answer on one screen. Debug
    /// builds only, and with the argument absent nothing is asked.
    private func auditPillsForCapture() async {
        guard ProcessInfo.processInfo.arguments.contains("-capturePillAudit") else { return }
        await shop.runPillAuditForCapture()
        isAuditingPills = true
    }

    private func openDepartmentForCapture() async {
        guard
            appliedCaptureDepartment == false,
            let handle = ProcessInfo.processInfo.captureDepartmentHandle
        else {
            return
        }
        appliedCaptureDepartment = true
        navigation.open(handle: handle)
    }

    private var captureProduct: Binding<Product?> {
        let handle = ProcessInfo.processInfo.captureProductHandle
        let wantsFirstProduct = ProcessInfo.processInfo.capturesFirstProduct
        let wantsMixedStock = ProcessInfo.processInfo.arguments.contains("-captureMixedStockProduct")
        return Binding(
            get: {
                if let handle {
                    return shop.products.first { $0.handle == handle }
                }
                // `-captureMixedStockProduct` opens a product the store sells in some sizes and not
                // others, preferring one whose sizes also arrive in an order a shopper would not
                // read, so one shot shows both the sold-out sizes and the order they are shown in.
                if wantsMixedStock {
                    let mixed = shop.products.filter { candidate in
                        candidate.sizes.isEmpty == false
                            && candidate.availableSizes.isEmpty == false
                            && candidate.availableSizes.count < candidate.sizes.count
                    }
                    return mixed.first { SizeOrder.sorted($0.sizes) != $0.sizes } ?? mixed.first
                }
                // No handle given: `-captureFirstProduct` opens the first product that has an
                // image, so a capture does not depend on a handle the workflow had to guess and does
                // not photograph a product the store has no picture for. With no image anywhere it
                // falls back to the first product rather than opening nothing.
                guard wantsFirstProduct else { return nil }
                return shop.products.first { $0.imageURL != nil } ?? shop.products.first
            },
            set: { _ in }
        )
    }
    #endif
}

#if DEBUG
private extension ProcessInfo {
    /// The handle given as `-captureProduct <handle>` on the command line, if any.
    /// True when the app was launched with `-captureFirstProduct`.
    var capturesFirstProduct: Bool { arguments.contains("-captureFirstProduct") }

    /// True when the app was launched with `-captureDrawer`.
    var capturesDrawer: Bool { arguments.contains("-captureDrawer") }

    /// True when the app was launched with `-captureSaved`.
    var capturesSaved: Bool { arguments.contains("-captureSaved") }

    /// True when the app was launched with `-captureWishlist`: save a few products, stay on Shop.
    var capturesWishlist: Bool { arguments.contains("-captureWishlist") }

    var captureDepartmentHandle: String? {
        guard
            let index = arguments.firstIndex(of: "-captureDepartment"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }

    /// The collection handle given as `-captureSearchCategory <handle>` on the command line, if any.
    var captureSearchCategory: String? {
        guard
            let index = arguments.firstIndex(of: "-captureSearchCategory"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }

    /// The tab named as `-captureTab <name>` on the command line, if any.
    var captureTab: String? {
        guard
            let index = arguments.firstIndex(of: "-captureTab"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }

    /// The size given as `-captureSize <size>` on the command line, if any.
    var captureSize: String? {
        guard
            let index = arguments.firstIndex(of: "-captureSize"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }

    /// The words given as `-captureSearchText <words>` on the command line, if any.
    var captureSearchText: String? {
        guard
            let index = arguments.firstIndex(of: "-captureSearchText"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }

    var captureProductHandle: String? {
        guard
            let index = arguments.firstIndex(of: "-captureProduct"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return arguments[arguments.index(after: index)]
    }
}
#endif

#Preview {
    ContentView(client: FixtureStorefrontClient())
        .environment(ShopStore())
        .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
