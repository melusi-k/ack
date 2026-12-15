import SwiftUI

/// The Account tab: what is saved on this phone, and the store's own service pages.
///
/// It is deliberately not a pretend account. Sign-in, profiles and order history are not built, so
/// the tab says so once, plainly, instead of showing a guest placeholder that looks like a broken
/// account. What it does carry is real: the saved products, and four rows that open the store's own
/// pages for delivery, returns, stores and contact.
/// Where the Account tab can go. One case today, because the tab has one screen of its own behind
/// it: the saved products.
enum AccountRoute: Hashable {
    case saved
}

struct AccountView: View {
    @Environment(WishlistStore.self) private var wishlist
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The store, so the saved grid can ask what the saved products are now.
    let client: any StorefrontClient
    /// The catalogue, so the capture of a stale list can save products the shop really has.
    @Environment(ShopStore.self) private var shop
    /// Taps on the Account tab while it is already showing.
    @Environment(TabReselection.self) private var reselection

    /// The service page on screen, if any. Held as state so the sheet opens from a row tap.
    @State private var openService: AccountService?
    /// What is pushed on top of the tab. Held here so a capture launch can open the Saved grid.
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
            List {
                // The A+ member card sits at the top of Account in the reference. The card is the
                // app's; the points are the account's, which this build does not have.
                Section {
                    AListCard()
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                }

                saved
                    .id(TabTop.marker)

                if dynamicTypeSize == .accessibility5 {
                    storeServices
                }

                // Orders, addresses and payment methods: the reference has them, and each needs the
                // customer account sign-in that is deferred, so each row says so and opens nothing.
                Section {
                    ForEach(AccountSummaryRow.allCases) { row in
                        LabeledContent {
                            Text(row.status)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        } label: {
                            Label(row.title, systemImage: row.symbol)
                        }
                    }
                } header: {
                    Text("Your account")
                } footer: {
                    Text("These need the store's customer account sign-in, which this build does not have yet. The rows are here so the tab matches the app; they open nothing until sign-in exists.")
                }

                if dynamicTypeSize != .accessibility5 {
                    storeServices
                }

                Section {
                    Text("Sign-in, profiles and order history are not built yet. When they are, they belong here.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: appMetadata("CFBundleShortVersionString"))
                    LabeledContent("Build", value: appMetadata("CFBundleVersion"))
                    LabeledContent("Store", value: AccountService.storeDomain)
                        .id("account-about")
                }
            }
            #if DEBUG
            .task {
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-captureAccountAbout") {
                    try? await Task.sleep(for: .seconds(3))
                    proxy.scrollTo("account-about", anchor: .bottom)
                } else if arguments.contains("-captureAccountServices") {
                    try? await Task.sleep(for: .seconds(3))
                    proxy.scrollTo("account-services", anchor: .top)
                }
            }
            #endif
            .onChange(of: reselection.count(for: .account)) { _, _ in
                withAnimation { proxy.scrollTo(TabTop.marker, anchor: .top) }
            }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(dynamicTypeSize == .accessibility5 ? .inline : .automatic)
            .navigationDestination(for: AccountRoute.self) { route in
                switch route {
                case .saved:
                    SavedView(client: client)
                }
            }
            #if DEBUG
            .task { await openSavedGridForCapture() }
            #endif
            .sheet(item: $openService) { service in
                if let url = service.url {
                    StorePageView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func appMetadata(_ key: String) -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              !value.isEmpty else { return "Unavailable" }
        return value
    }

    private var storeServices: some View {
        Section {
            ForEach(AccountService.all) { service in
                Button {
                    openService = service
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(service.title)
                                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            if dynamicTypeSize != .accessibility5 {
                                Text(service.detail)
                                    .font(.footnote)
                                    .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "arrow.up.right.square")
                            .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                // Automatic list-button tint also tinted the secondary copy green, leaving it
                // too faint in dark mode. These rows use the same text tokens as the rest of Account.
                .buttonStyle(.plain)
                .accessibilityHint(dynamicTypeSize == .accessibility5
                                   ? service.detail
                                   : "Opens the store's website inside the app")
            }
        } header: {
            Text("Store services").id("account-services")
        } footer: {
            Text("Each of these opens \(AccountService.storeDomain) inside the app. They are the store's website, not screens this app built.")
        }
    }

    private var saved: some View {
        Section {
            NavigationLink(value: AccountRoute.saved) {
                LabeledContent {
                    Text(wishlist.isEmpty ? "Empty" : "\(wishlist.count) in wishlist")
                } label: {
                    Label("Wishlist", systemImage: "heart")
                }
            }
        } footer: {
            if dynamicTypeSize != .accessibility5 {
                Text("Your wishlist lives on this phone only. There is no account to keep it, so deleting the app deletes it.")
            }
        }
    }

    #if DEBUG
    /// A hook for capturing the Saved grid on CI: launched with `-captureSavedGrid`, the app pushes
    /// the grid once the tab has drawn. Debug builds only, and with the argument absent nothing
    /// happens.
    private func openSavedGridForCapture() async {
        guard ProcessInfo.processInfo.arguments.contains("-captureSavedGrid") else { return }
        if ProcessInfo.processInfo.arguments.contains("-captureSavedStale") {
            await seedStaleWishlistForCapture()
        }
        if ProcessInfo.processInfo.arguments.contains("-captureSavedOne") {
            await seedOneSavedProductForCapture()
        }
        try? await Task.sleep(for: .seconds(4))
        path.append(AccountRoute.saved)
    }

    /// A hook for capturing the one-item case: saves a single product the shop really has, so the
    /// grid is drawn with exactly one card. Debug builds only.
    private func seedOneSavedProductForCapture() async {
        func isFromTheStore(_ product: Product) -> Bool {
            product.variants.contains { CartPermalink.numericVariantID($0.id) != nil }
        }
        var attempts = 0
        while shop.products.filter(isFromTheStore).isEmpty, attempts < 30 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }
        guard let product = shop.products.first(where: isFromTheStore) else { return }
        wishlist.seedForCapture([product])
    }

    /// A hook for capturing a saved list that has been sitting on a phone: two real products, the
    /// first saved at a price R200 higher than the shop has it now, the second saved under an id the
    /// shop does not have. The grid then asks the shop, so the shot carries a price that moved and a
    /// product that is gone. Debug builds only, and with the argument absent nothing is saved.
    private func seedStaleWishlistForCapture() async {
        // The grid's sample catalogue is on screen before the store answers, and a sample product's
        // id means nothing to the shop: saving one would prove nothing about a price the shop moved.
        // Wait for products the store itself sent, which are the ones with a numeric variant id.
        func isFromTheStore(_ product: Product) -> Bool {
            product.variants.contains { CartPermalink.numericVariantID($0.id) != nil }
        }
        var attempts = 0
        while shop.products.filter(isFromTheStore).count < 2, attempts < 30 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }
        let store = shop.products.filter(isFromTheStore)
        guard store.count >= 2 else { return }

        let moved = store[0].atPriceForCapture(store[0].price + 200)
        let gone = Product(
            id: "gid://shopify/Product/99999999999999",
            handle: "a-saved-product-the-shop-no-longer-has",
            title: "Saved product the shop no longer has",
            collection: store[1].collection,
            price: store[1].price,
            sizes: store[1].sizes,
            isAvailable: true,
            imageURL: store[1].imageURL
        )
        wishlist.seedForCapture([moved, gone])
    }
    #endif
}

#Preview {
    AccountView(client: FixtureStorefrontClient())
        .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
        .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
}
