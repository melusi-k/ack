import SwiftUI

/// The Account tab: what is saved on this phone, and the store's own service pages.
///
/// It is deliberately not a pretend account. Sign-in, profiles and order history are not built, so
/// the tab says so once, plainly, instead of showing a guest placeholder that looks like a broken
/// account. What it does carry is real: the saved products, and four rows that open the store's own
/// pages for delivery, returns, stores and contact.
struct AccountView: View {
    @Environment(WishlistStore.self) private var wishlist

    /// The service page on screen, if any. Held as state so the sheet opens from a row tap.
    @State private var openService: AccountService?

    var body: some View {
        NavigationStack {
            List {
                saved

                Section {
                    ForEach(AccountService.all) { service in
                        Button {
                            openService = service
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(service.title)
                                        .foregroundStyle(.primary)
                                    Text(service.detail)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 8)
                                Image(systemName: "arrow.up.right.square")
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .accessibilityHint("Opens the store's website inside the app")
                    }
                } header: {
                    Text("Store services")
                } footer: {
                    Text("Each of these opens \(AccountService.storeDomain) inside the app. They are the store's website, not screens this app built.")
                }

                Section {
                    Text("Sign-in, profiles and order history are not built yet. When they are, they belong here.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: "0.1")
                    LabeledContent("Store", value: AccountService.storeDomain)
                }
            }
            .navigationTitle("Account")
            .sheet(item: $openService) { service in
                if let url = service.url {
                    StorePageView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }

    private var saved: some View {
        Section {
            NavigationLink {
                SavedView()
            } label: {
                LabeledContent {
                    Text(wishlist.isEmpty ? "Empty" : "\(wishlist.count) saved")
                } label: {
                    Label("Saved", systemImage: "heart")
                }
            }
        } footer: {
            Text("Saved products live on this phone only. There is no account to keep them, so deleting the app deletes them.")
        }
    }
}

#Preview {
    AccountView()
        .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
