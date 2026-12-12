import SwiftUI

/// The Ackermans brand, as tokens.
///
/// Every colour and size here was read from the live storefront, and `docs/BRAND.md`
/// records the hex and the exact URL each one came from. Views read these tokens instead
/// of writing colour literals; `BrandTokenTests` fails a view that does not.
enum BrandTokens {

    // MARK: - Palette

    /// The raw values, with the names `docs/BRAND.md` uses. Prefer the semantic tokens
    /// below; reach for these only when a token does not fit.
    enum Palette {
        static let brandGreen = Color(rgb: 0x00A655)
        static let brandGreenPressed = Color(rgb: 0x008040)
        static let ink = Color(rgb: 0x000000)
        static let paper = Color(rgb: 0xFCFCFC)
        static let paperSecondary = Color(rgb: 0xF5F5F5)
        static let border = Color(rgb: 0xEEEEEE)
        static let textSecondary = Color(rgb: 0x625F5F)
        static let sale = Color(rgb: 0xA60000)
        static let field = Color(rgb: 0xFFFFFF)
        static let onAccent = Color(rgb: 0xFFFFFF)
        static let darkSurface = Color(rgb: 0x000000)
        static let darkSurfaceRaised = Color(rgb: 0x1E1E1E)
        static let darkText = Color(rgb: 0xFFFFFF)
        static let darkTextSecondary = Color(rgb: 0xC9C9C9)
        static let darkBorder = Color(rgb: 0x4B4B4B)
        static let darkSale = Color(rgb: 0xE84E4E)
    }

    /// Every documented hex, by the name `docs/BRAND.md` gives it. The tests compare this
    /// table against the document, so neither can drift from the other.
    static let documentedHexes: [(name: String, hex: UInt32)] = [
        ("brandGreen", 0x00A655),
        ("brandGreenPressed", 0x008040),
        ("ink", 0x000000),
        ("paper", 0xFCFCFC),
        ("paperSecondary", 0xF5F5F5),
        ("border", 0xEEEEEE),
        ("textSecondary", 0x625F5F),
        ("sale", 0xA60000),
        ("field", 0xFFFFFF),
        ("onAccent", 0xFFFFFF),
        ("darkSurface", 0x000000),
        ("darkSurfaceRaised", 0x1E1E1E),
        ("darkText", 0xFFFFFF),
        ("darkTextSecondary", 0xC9C9C9),
        ("darkBorder", 0x4B4B4B),
        ("darkSale", 0xE84E4E)
    ]

    // MARK: - Semantic colour

    /// What a colour is for, in light and dark. These follow the store's own schemes:
    /// `.m-color-default` for light and `.m-color-dark` for dark.
    enum ColorRole {
        /// The page background.
        static let surface = adaptive(light: Palette.paper, dark: Palette.darkSurface)
        /// A raised panel, card or footer.
        static let surfaceRaised = adaptive(light: Palette.paperSecondary, dark: Palette.darkSurfaceRaised)
        /// Body copy and headings.
        static let textPrimary = adaptive(light: Palette.ink, dark: Palette.darkText)
        /// Muted copy.
        static let textSecondary = adaptive(light: Palette.textSecondary, dark: Palette.darkTextSecondary)
        /// Hairlines and dividers.
        static let border = adaptive(light: Palette.border, dark: Palette.darkBorder)
        /// The brand green, for emphasis, the mark and accents. Not for small body copy.
        static let accent = Palette.brandGreen
        /// Pressed state of anything filled with the accent.
        static let accentPressed = Palette.brandGreenPressed
        /// The fill of a primary button: black in light, white in dark, as the theme does.
        static let actionFill = adaptive(light: Palette.ink, dark: Palette.darkText)
        /// Text and glyphs on `actionFill` or on `accent`.
        static let onAction = adaptive(light: Palette.onAccent, dark: Palette.ink)
        /// A sale price or a sale badge. Never the only signal that something is reduced.
        static let sale = adaptive(light: Palette.sale, dark: Palette.darkSale)
        /// A text field or an input surface.
        static let field = adaptive(light: Palette.field, dark: Palette.darkSurfaceRaised)
    }

    /// The same roles as `UIColor`, for the UIKit surfaces SwiftUI does not style: the tab bar's
    /// own background and its item colours.
    enum UIKitRole {
        /// The page background.
        static let surface = adaptiveUIColor(light: Palette.paper, dark: Palette.darkSurface)
        /// A raised panel: the tab bar's background.
        static let surfaceRaised = adaptiveUIColor(light: Palette.paperSecondary, dark: Palette.darkSurfaceRaised)
        /// Hairlines and dividers.
        static let border = adaptiveUIColor(light: Palette.border, dark: Palette.darkBorder)
        /// Body copy and the selected item.
        static let textPrimary = adaptiveUIColor(light: Palette.ink, dark: Palette.darkText)
        /// Muted copy and unselected glyphs.
        static let textSecondary = adaptiveUIColor(light: Palette.textSecondary, dark: Palette.darkTextSecondary)
        /// The brand green, for the selected item.
        static let accent = UIColor(Palette.brandGreen)
    }

    // MARK: - Type

    /// The store's mobile type column, in points, and the fonts that carry it.
    ///
    /// The site sets Roboto, which iOS does not have, so the fonts below are the system
    /// font at the brand's sizes and weights, expressed as Dynamic Type styles so they
    /// grow with the reader's setting. `docs/BRAND.md` records the site's exact sizes and
    /// where each font role lands.
    enum Typography {
        /// Heading sizes as the site sets them, mobile column.
        enum Size {
            static let display: CGFloat = 30
            static let title: CGFloat = 22
            static let section: CGFloat = 18
            static let body: CGFloat = 14
            static let label: CGFloat = 14
            static let caption: CGFloat = 11
        }

        /// h1, 30pt bold on the site.
        static let display = Font.system(.largeTitle, weight: .bold)
        /// h2, 22pt bold on the site, and the same size here.
        static let title = Font.system(.title2, weight: .bold)
        /// h3, 18pt bold on the site.
        static let section = Font.system(.headline)
        /// Body copy, 14pt regular on the site.
        static let body = Font.system(.subheadline)
        /// Buttons, 14pt at weight 500 on the site.
        static let label = Font.system(.subheadline, weight: .medium)
        /// h4, 11pt on the site.
        static let caption = Font.system(.caption2)
    }

    // MARK: - Shape

    /// Corner radii, from the store's own components: FoxKit's 4pt buttons, the PWA's
    /// 8pt, 12pt and 16pt panels, and its 999pt pills.
    enum Radius {
        static let small: CGFloat = 4
        static let medium: CGFloat = 8
        static let large: CGFloat = 12
        static let pill: CGFloat = 999
    }
}

/// A colour that follows the interface style, built from two documented values.
private func adaptive(light: Color, dark: Color) -> Color {
    Color(uiColor: adaptiveUIColor(light: light, dark: dark))
}

/// The same pair as a `UIColor`, so a UIKit surface and a SwiftUI view cannot drift apart.
private func adaptiveUIColor(light: Color, dark: Color) -> UIColor {
    UIColor { traits in
        UIColor(traits.userInterfaceStyle == .dark ? dark : light)
    }
}

private extension Color {
    /// A colour from a packed `0xRRGGBB` value.
    init(rgb: UInt32) {
        self.init(
            .sRGB,
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            opacity: 1
        )
    }
}
