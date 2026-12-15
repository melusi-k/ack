import SwiftUI

/// The A-List hero: a designed panel in the brand green, not a photograph.
///
/// The reference app's hero carries its own model photography and the circular A-List badge, which
/// are the app's assets and not the store's. This panel is the same block built from what the app
/// has: the name, the heading, the line of copy and the button that opens the A-List catalogue. It
/// is drawn as a panel rather than dressed up as the photograph it is not.
struct AListHeroPanel: View {
    var collectionHandle: String = "a-list"

    var body: some View {
        NavigationLink(value: ShopRoute.catalogue(handle: collectionHandle)) {
            VStack(alignment: .leading, spacing: 8) {
                Text("A-LIST")
                    .font(BrandTokens.Typography.caption.weight(.semibold))
                    .tracking(2)
                    .foregroundStyle(BrandTokens.Palette.onAccent)

                Text("Your A-list Wardrobe")
                    .font(BrandTokens.Typography.title)
                    .foregroundStyle(BrandTokens.Palette.onAccent)
                    .fixedSize(horizontal: false, vertical: true)

                Text("The pieces our stylists picked this season.")
                    .font(BrandTokens.Typography.caption)
                    .foregroundStyle(BrandTokens.Palette.onAccent.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)

                Text("Shop Now")
                    .font(BrandTokens.Typography.label)
                    .foregroundStyle(BrandTokens.Palette.ink)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(BrandTokens.Palette.onAccent)
                    .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.pill))
                    .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(BrandTokens.ColorRole.accent)
            .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.large))
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home-hero")
        .accessibilityLabel("A-List. Your A-list Wardrobe. Shop Now")
    }
}
