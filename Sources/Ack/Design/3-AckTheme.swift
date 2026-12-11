import SwiftUI

/// Colours used across the app.
///
/// The accent is the brand green, `#00A655`: the colour of the store's wordmark and of its own
/// primary buttons. `BrandTokens` is the source of the value, and `docs/BRAND.md` records the URL
/// it was read from. The red this used to be was the store's sale colour, not its brand.
///
/// The per-collection surfaces below are placeholders behind a product tile, chosen so the grid
/// reads as sections until the storefront's own photography fills it.
enum AckTheme {
    static let accent = BrandTokens.ColorRole.accent

    /// A soft background for a product placeholder, chosen per collection so the grid reads as sections.
    static func surface(for collection: ProductCollection) -> Color {
        switch collection {
        case .womenswear:
            Color(red: 0.96, green: 0.90, blue: 0.91)
        case .menswear:
            Color(red: 0.88, green: 0.91, blue: 0.96)
        case .kids:
            Color(red: 0.93, green: 0.95, blue: 0.88)
        case .homeware:
            Color(red: 0.95, green: 0.93, blue: 0.88)
        case .other:
            Color(uiColor: .secondarySystemBackground)
        }
    }
}
