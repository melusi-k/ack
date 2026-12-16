import SwiftUI

/// For You as its own screen.
///
/// The reference app gives For You a pill of its own; the feed already draws these rows, so the pill
/// opens the same rows as a screen rather than a collection dressed up as a recommendation. Each row
/// still says where it came from, because the app has no personalisation source beyond what the
/// shopper has saved on this phone.
struct ForYouView: View {
    let client: any StorefrontClient

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForYouSection(client: client)
            }
            .padding(.vertical)
        }
        .background(BrandTokens.ColorRole.surface)
        .navigationTitle("For You")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("for-you")
    }
}

#Preview {
    NavigationStack {
        ForYouView(client: FixtureStorefrontClient())
    }
    .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
    .environment(WishlistStore(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
