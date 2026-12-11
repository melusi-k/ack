# Ackermans brand: colour, type and logo

Every value here was read from the live storefront on 11 December 2026, from the public
site and the Shopify theme assets it serves. Nothing is taken from a third-party brand
guide, and nothing is eyeballed off a screenshot. Each row names the file the value came
from, so it can be re-checked.

`Sources/Ack/Design/BrandTokens.swift` holds these as Swift tokens. No view should use a
colour literal; `Tests/AckTests/BrandTokenTests.swift` enforces that.

## Where the theme declares its colours

The storefront is a Shopify theme that exposes its palette as CSS custom properties on
`:root` and on colour schemes (`.m-color-default`, `.m-color-dark`, `.m-color-footer`,
`.m-color-badge-*`). Those declarations are inlined in the home page HTML
(<https://www.ackermans.co.za/>), which is the source of record below.

## Palette

| Token | Hex | Role | Read from |
|---|---|---|---|
| `brandGreen` | `#00A655` | The brand green: the wordmark's fill and the accent | `ack-logo_0735de8c68beb82a_svg.svg` (`fill="#00A655"`), <https://www.ackermans.co.za/cdn/shop/files/ack-logo_0735de8c68beb82a_svg.svg?v=1719910494>; also `--foxkit-btn-primary-bg: rgba(0, 166, 85, 1)` in the home page `:root` |
| `brandGreenPressed` | `#008040` | Pressed state of a green control | `.pwa-modal__button--primary:hover`, `.pwa-float-button:hover` in `pwa-styles.css`, <https://www.ackermans.co.za/cdn/shop/t/31/assets/pwa-styles.css> |
| `ink` | `#000000` | Body text, headings and the default button fill | `--color-foreground: 0,0,0`, `--color-heading: 0,0,0`, `--color-button: 0,0,0` in `.m-color-default` |
| `paper` | `#FCFCFC` | Page background | `--color-background: 252,252,252` in `.m-color-default` |
| `paperSecondary` | `#F5F5F5` | Raised surfaces, the footer and inset panels | `--color-background-secondary: 245,245,245` in `.m-color-default`; `--gradient-background: #f5f5f5` in `.m-color-footer` |
| `border` | `#EEEEEE` | Hairlines and dividers | `--color-border: 238,238,238` in `.m-color-default` |
| `textSecondary` | `#625F5F` | Muted copy | `--color-foreground-secondary: 98,95,95` in `.m-color-footer` |
| `sale` | `#A60000` | Sale price, sale badge | `--color-price-sale: 166,0,0` and the `.m-color-badge-sale` background in `.m-color-default` |
| `field` | `#FFFFFF` | Text field and form surface | `--color-form-field: 255,255,255` in `.m-color-default` |
| `onAccent` | `#FFFFFF` | Text on a green or black fill | `--color-button-text: 255,255,255`; `.pwa-modal__button--primary { color: #fff }` |

Dark scheme, from `.m-color-dark` in the same page:

| Token | Hex | Role | Read from |
|---|---|---|---|
| `darkSurface` | `#000000` | Page background | `--color-background: 0,0,0` in `.m-color-dark` |
| `darkSurfaceRaised` | `#1E1E1E` | Raised panels in dark | `@media(prefers-color-scheme:dark){.pwa-modal__content{background:#1e1e1e}}` in `pwa-styles.css` |
| `darkText` | `#FFFFFF` | Text and headings | `--color-foreground: 255,255,255`, `--color-heading: 255,255,255` |
| `darkTextSecondary` | `#C9C9C9` | Muted copy | `--color-foreground-secondary: 201,201,201` |
| `darkBorder` | `#4B4B4B` | Hairlines and dividers | `--color-border: 75,75,75` |
| `darkSale` | `#E84E4E` | Sale price in dark | `--color-price-sale: 232,78,78` |

## Type

Read from the `@font-face` blocks and the `:root` typography variables inlined in the home
page HTML.

- Family: **Roboto**, served from `//www.ackermans.co.za/cdn/fonts/roboto/` (weights 400,
  600, 700, 900, plus italics).
- Stack: `'Roboto', Arial, 'Helvetica Neue', Helvetica, sans-serif`
  (`--font-stack`), with `--font-stack-header: Roboto, sans-serif`.
- Weights: body 400; header 700, with 600 as the lighter and 900 as the bolder cut;
  buttons 500.
- Base size: 14px (`--font-base-size: 14`), line height 22px (`--base-line-height: 22`).
- Heading scale, mobile / tablet / desktop in px: h1 30 / 35 / 50, h2 22 / 25 / 32,
  h3 18 / 20 / 26, h4 11 / 11 / 14, h5 14 / 15 / 15, h6 14 / 14 / 14.
- Heading letter spacing: 0 (`--heading-letter-spacing: 0px`).

The app takes the mobile column, because it is a phone layout. iOS has no Roboto, so
`BrandTokens.Type` uses the system font at the same sizes and weights. Bundling Roboto
would add a third-party asset and needs the owner's approval; until then the sizes and
weights carry the brand, not the typeface.

## Logo

Three files, all served by the site. None is redrawn, retraced or re-coloured.

| Asset | File in the app | Original | What it is |
|---|---|---|---|
| Wordmark | `BrandLogo.imageset/ack-wordmark.svg` | <https://www.ackermans.co.za/cdn/shop/files/ack-logo_0735de8c68beb82a_svg.svg?v=1719910494> | The "ACKERMANS" wordmark, single path, `fill="#00A655"`, 171 x 22. This is the header logo (rendered at 170px on desktop, 135px on mobile) and the `logo` in the site's `Organization` structured data. |
| Square mark | `BrandMark.imageset/ack-mark.svg` | <https://www.ackermans.co.za/cdn/shop/t/31/assets/logo-pwa.svg?v=101207849286425013611796049693> | 192 x 192 green tile with the white "A". The PWA icon and the icon in the site's `manifest.json`, declared `maskable`, which is why the mark runs to the tile's edge. |
| App icon | `BrandAppIcon.imageset/ack-app-icon-1024.png` | Same file as the square mark, rasterised at 1024 x 1024 | The square mark at the size iOS wants. Rendered from the site's own SVG, so no detail is invented. |

The favicon (`Ackermans-favicon.png`, <https://www.ackermans.co.za/cdn/shop/files/Ackermans-favicon.png?v=1783067030>)
is the same artwork at 32px and adds nothing, so it is not carried separately.

The site publishes no white or knockout wordmark, and no lockup with a tagline. The
wordmark is green on light; on a dark surface it needs a white version, which does not
exist in the theme, so do not place it on black without the owner's decision.

## How the brand colours were separated from page noise

The home page is full of colours that belong to a campaign, a third party or a component
library. These were read and deliberately left out:

- **Social login buttons**: `--social-login-fb-color: #4267B2`, Google `#dd4b39`, Apple
  `#000`, and the rest. Those are the providers' colours.
- **Google's own blue** in the PWA install prompt: `#1A73E8`, `#1557B0`, `#4285F4`. That is
  a Chrome/Google interface colour, not an Ackermans one.
- **Campaign badges**: `--color-background: 192,245,240` (`#C0F5F0`, "new") and
  `60,60,60` (`#3C3C3C`, "hot"). They belong to a badge scheme that changes with the
  campaign, and neither appears in the wordmark, the header or a primary control.
- **The foxkit badge red** `#DA3F3F` and the button hover black `#000000`: component
  defaults from the FoxKit app, not brand values.

What survived is what the brand itself uses: the green in the wordmark and in the primary
button, the black/white/paper trio the theme uses for text, surfaces and borders, and the
`#A60000` sale red, which is the one red the store uses for price and badge.

## Where the sources disagree

Three greens appear across the site's own files:

| Value | Where |
|---|---|
| `#00A655` | The wordmark SVG's `fill`, `--foxkit-btn-primary-bg`, the breadcrumb hover, the wishlist button, every `#00a655` in `pwa-styles.css` |
| `#00A651` | `theme_color` in the site's `manifest.json` |
| `#259E4F` | The background of the square PWA mark (`logo-pwa.svg`), which is an auto-traced copy of the raster icon |

**Picked `#00A655`.** It is the value in the actual logo artwork and the value the CSS
design system uses everywhere else; `#00A651` is a one-off in the manifest and `#259E4F` is
a tracing artefact of the icon, not a colour anyone chose. `BrandTokens` uses `#00A655`
for the accent and keeps the square mark's own tile colour inside the SVG, untouched.

The theme's default button is black (`--color-button: 0,0,0`), while the FoxKit product
components use green (`--foxkit-btn-primary-bg: rgba(0, 166, 85, 1)`). Both are the
store's own choices, for different components, so both are recorded: `actionFill` is black
for the app's primary button, matching the theme's own button token, and `accent` is the
green, for emphasis, links and the mark. If the owner prefers green primary buttons, that
is a one-line change in `BrandTokens`, not a re-read of the site.

## What the app does today

`Sources/Ack/Design/AckTheme.swift` sets `accent` to `Color(red: 0.89, green: 0.05, blue: 0.19)`,
a red, with the comment that it is "the Ackermans red from the store's wordmark". The
wordmark is green: that comment is wrong and so is the colour. The red the store does use
is `#A60000`, and it means sale, not brand.

This change does not edit `AckTheme.swift` or any view. `BrandTokens` is the correct
source; the builder adopts it in its own changes, and `AckTheme.accent` should then go.

## Not settled

- Roboto is not bundled (see Type).
- The wordmark has no dark-surface variant (see Logo).
- Contrast, measured from these hexes: white on `#00A655` is 3.19:1, which passes for large
  text and for controls (3:1) but not for small copy; white on the pressed `#008040` is
  5.05:1. `#00A655` on black is 6.59:1 and `#A60000` on white is 8.01:1. So a green button
  takes white text at 17pt and up, and black text or the pressed green below that.
