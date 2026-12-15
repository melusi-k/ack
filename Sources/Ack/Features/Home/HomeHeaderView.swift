import SwiftUI

/// The top of the home screen: the store's wordmark, the way into the shop menu, and the search
/// field.
///
/// The reference app also greets the shopper by name and carries a notification bell. Both come
/// from the customer's account, which this phase does not have, so neither is drawn: the header
/// does not invent a name and does not show a bell that opens nothing.
///
/// The search field is a button, not a text field. The Search tab owns the typing, so the app has
/// one search box rather than two that can disagree, and tapping the field takes the shopper there.
struct HomeHeaderView: View {
    @Environment(ShopNavigationModel.self) private var navigation

    /// Called when the shopper taps the search field.
    var openSearch: () -> Void = {}

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // The reference's header has no menu button. The app's curated shops and its
                // department drawer live behind this one, so it stays until the Shop tab carries
                // them, rather than losing the route to those screens.
                Button {
                    navigation.isDrawerPresented = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                        .frame(width: 24, height: 24, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open the shop menu")

                Image("BrandLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 24)
                    .accessibilityLabel("Ackermans")
                    .accessibilityIdentifier("home-wordmark")

                Spacer(minLength: 12)
            }
            .padding(.horizontal)

            Button(action: openSearch) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15))
                    Text("Search")
                        .font(BrandTokens.Typography.body)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(BrandTokens.ColorRole.field)
                .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.pill))
                .overlay {
                    RoundedRectangle(cornerRadius: BrandTokens.Radius.pill)
                        .stroke(BrandTokens.ColorRole.border, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal)
            .accessibilityLabel("Search the shop")
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(BrandTokens.ColorRole.surface)
    }
}

#Preview {
    HomeHeaderView()
        .environment(ShopNavigationModel())
}
