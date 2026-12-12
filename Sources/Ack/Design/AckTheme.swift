import SwiftUI

/// Colours used across the app.
///
/// The accent is the brand green, `#00A655`: the colour of the store's wordmark and of its own
/// primary buttons. `BrandTokens` is the source of the value, and `docs/BRAND.md` records the URL
/// it was read from. The red this used to be was the store's sale colour, not its brand.
enum AckTheme {
    static let accent = BrandTokens.ColorRole.accent
}
