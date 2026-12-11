# Proposal: a block-built home screen

Status: proposal, no code. Written 11 December 2026 from the live home page at
<https://www.ackermans.co.za/> (23 `shopify-section` wrappers, read from the served HTML).

**Decision taken: no metaobject. The content pieces and banners are the app's own, captured
from the site and shipped inside the app. Products come first.** The record below of why the
Storefront API cannot serve sections stays in, because it is the reason for that decision.

The question this answers: the store's landing page is a stack of blocks, and the app should
feel like the same shop. Can the app render that stack, and what drives each block?

Short answer: **half of it is available through the Storefront API and half of it is not.**
Everything that is a collection, a product list or a menu can be read today. Everything that
is a banner, a tile, a promo card or the announcement bar is a theme setting, and the
Storefront API has no way to read a section or a section setting. Those are captured from the
site and shipped inside the app.

## What the page actually is

In document order. The section name is the theme's own, from the `shopify-section-…` id.

| # | Section (theme type) | What it is for | Where its content comes from |
|---|---|---|---|
| 1 | `header` | Logo, search, account, bag, and the mega menu | **Menus** (`main-menu` style handles), theme settings for the logo |
| 2 | `announcement` | The thin promo bar above the header, mobile variant | **Section setting** (text + link), one block |
| 3 | `desktop_layout1` | Four-image tile row, desktop | **Section blocks**: image picker + link per block, one section for desktop and one for mobile |
| 4 | `mobile_layout1` | The same row as four different crops for phones | **Section blocks**, separate section with its own images |
| 5 | `collection_list` | "Festive Gifting For Less": gift cards by price | **Section blocks**: image + link per card, each pointing at a collection |
| 6 | `collection_list` | "Shop our Trending Categories": category cards | **Section blocks**: image + link per card, pointing at collections |
| 7 | `featured_collection` | "New Arrivals" product carousel | **A collection** (handle) + product list |
| 8 | `featured_collection` | Second carousel, same collection in the served page | **A collection** (handle) |
| 9 | `image_with_text_1` | Two promo cards: "Dresses For R189.95", "Holiday Mode On" | **Section blocks**: image + heading + link to a collection |
| 10 | `empty_space` | Vertical spacing | **Section setting** |
| 11 | `cstm_featured_collection` | Football shop carousel with a tall featured image | **A collection** + a **section setting** for the image |
| 12 | `featured_collection` | "The Essentials Shop" carousel | **A collection** (handle) |
| 13 | `featured_collection` | Repeat of the essentials carousel | **A collection** (handle) |
| 14 | `image_with_text_1` | Two cards: the account card and Foneyam | **Section blocks**: image + link to a page |
| 15 | `empty_space` | Spacing | **Section setting** |
| 16 | `image_with_text_2` (`hero`) | Full-width banner pair, "Financial Services" | **Section blocks**: image + link |
| 17 | `empty_space` | Spacing | **Section setting** |
| 18 | `age-verifier-popup` | Age gate | **Section settings**, web-only behaviour |
| 19 | `m-app-section` | An embedded app block (social login styling in the served markup) | **App block**, installed by an app |
| 20 | `footer` | Link columns, payment icons, newsletter | **Menus** + section settings + payment icons |
| 21 | `mobile-sticky-bar` | Bottom bar with quick links | **Section settings**, web-only |
| 22 | `cart-drawer` | Slide-out bag | Web-only UI, cart data is the API's `cart` |
| 23 | `otp-section` | The login / one-time-password modal | Web-only |

Two things follow from the table. First, the merchandising blocks (3, 4, 5, 6, 9, 14, 16) are
**images and links chosen in the theme editor**, not collections with a picture: the images are
files in `cdn/shop/files`, not collection images, and several point at `/pages/…` rather than a
collection. Second, the carousels (7, 8, 11, 12, 13) are the only blocks whose content is a
**real collection**, which is exactly what the Storefront API is good at.

There are no metaobjects behind any of it in the served page. "Metafield" appears 158 times in
the HTML, all of it in scripts and app markup, not as page content.

## What the Storefront API can serve

| Block | Available today? | How |
|---|---|---|
| Product carousels (7, 8, 11, 12, 13) | **Yes** | `collection(handle:){ products(first: n) }`, with sort and filters on the products connection |
| Category cards that link to collections (6, partly) | **Yes, minus the artwork** | `collections(first: n)` gives title, handle, description and `image`; the card images here are section files, not collection images |
| Header and footer navigation (1, 20) | **Yes** | `menu(handle:)` returns up to three levels of items linking to collections, products, pages, blogs or URLs |
| Hero, tiles, promo cards, gift cards, spacing (3, 4, 5, 9, 10, 14, 15, 16, 17) | **No** | These are `section` and `block` objects that exist only inside a Liquid theme. The Storefront API's query surface is products, collections, menus, pages, blogs, articles, metaobjects, metafields, shop and cart; it has no sections endpoint, and Shopify documents sections as Liquid files with schema settings edited in the theme editor |
| Announcement bar (2) | **No** | Section setting |
| App block, age gate, sticky bar, cart drawer, login modal (18, 19, 21, 22, 23) | **No, and should not be** | Web behaviour |

The gap is not a missing query. A section setting is a value in the theme's
`settings_data.json`, which the Storefront API never exposes; the Admin API is the only route
to theme files and it is not something an app should read at runtime.

## Why the banners have to be ours

There is no query that returns a section. A section setting is a value in the theme's
`settings_data.json`, which the Storefront API never exposes, and the Admin API is the only
route to theme files and is not something an app should read at runtime. So a banner, a tile or
a promo card cannot be read from the shop as the shop shows it.

**The decision: capture them from the site and ship them in the app.** The content and the
images come from the pages themselves, the same way the brand assets were taken, and each one
is recorded in this document with the URL it came from, so a later change is a re-capture and
not an archaeology exercise. Nothing here depends on the merchant publishing anything.

What that costs, stated plainly:

- A banner change is an app release. That is acceptable while the app is young and the home
  screen is being tuned; it stops being acceptable the moment marketing wants to change a hero
  on a Friday afternoon.
- The capture is a snapshot. Prices and "from R…" claims on a banner go stale silently, so any
  banner that names a price must be re-checked when it ships, or not carry a price at all.

If that trade ever stops fitting, the replacement is a `home_block` metaobject — `kind`,
`heading`, `image`, `link`, `position`, `active` — read with
`metaobjects(type: "home_block", first: n)`, which Shopify documents for merchant-defined
content. It needs the `unauthenticated_read_metaobjects` scope on the storefront token and
someone maintaining the entries. The block model below does not change if we move: only the
source of the blocks does.

## Proposed SwiftUI model

A feed of blocks, decoded from whichever source above, rendered by a `switch`:

```swift
enum HomeBlock: Identifiable {
    case hero(Hero)                       // image, headline, optional body, destination
    case categoryStrip([CategoryTile])    // title, collection handle, image
    case productCarousel(Carousel)        // title, collection handle, products
    case promoCard(PromoCard)             // image, headline, destination
    case spacer(Spacing)                  // small, medium, large
}
```

What each needs:

- `Hero`: image URL (or bundled asset), headline, optional subhead, destination (collection,
  product, page or URL).
- `CategoryTile`: title, `collection` handle, optional image. Rendered from
  `collections(first:)` when the merchant has not given an image.
- `Carousel`: title, collection handle, the first 8-10 products of that collection, a "see all"
  destination. Products come from `collection(handle:){products(first:)}`; the block holds the
  handle, not the products, so the carousel can page.
- `PromoCard`: image, headline, destination.
- `Spacer`: a spacing token, never a number in a view.

First version, in order. This is an ecommerce app, so products lead and the content pieces
support them:

1. `categoryStrip` — the trending categories, driven by collections the app already has.
2. `productCarousel` — new arrivals, straight from the collection.
3. `productCarousel` — the essentials.
4. `promoCard` — one seasonal piece, captured from the site.
5. `hero` — one banner, captured from the site, last rather than first.

That is four of the page's block kinds and five blocks. Three of the five are collection-driven
and work against the store today; the promo card and the hero are the captured ones. The
bundled images live in the asset catalogue beside the brand assets, with their source URLs
recorded here.

Deliberately not modelled in v1: the announcement bar (a web promo that duplicates the push
channel), the age gate (an alcohol rule that does not apply to this catalogue's categories),
the app-install prompt, the sticky bar and the cart drawer (the app's own tab bar and bag
screen are the native equivalents).

## Web-only artefacts, not to be modelled

- `age-verifier-popup` and `otp-section`: modal web flows with no place in a native app.
- The PWA install banner and update prompt in `pwa-styles.css`: an artefact of the site being
  installable, which is what the app replaces.
- `cart-drawer`: a slide-over that exists because the web page has no bag screen.
- `mobile-sticky-bar`: a bottom bar that duplicates the app's tab bar.
- `m-app-section`: an app block whose content belongs to a third-party app, not to the shop.
- The two `desktop_layout1` / `mobile_layout1` sections: one page implemented twice for two
  viewports. The app needs one, sized by the device, not two sets of images.

## What this means for the build

- The home screen is **not** a mirror of the web page. It is a stack of five blocks: three
  driven by collections the store serves, two captured pieces.
- Banners and content pieces are the app's own, captured from the site and shipped in the
  bundle. A change to one is an app release; that is the accepted trade for now, and the
  metaobject route is recorded above for when it stops fitting.
- Products first. The feed leads with collections the store serves, and the captured pieces
  sit between them rather than above them.
- Everything else on the page that is a promotion, a popup or a web navigation affordance is
  out of scope.

## Sequencing

Not yet. The home blocks come after search, product detail and the bag. When we build them, the
content pieces and images are captured from the site the way the brand assets were, and each
one is recorded here with the URL it came from.
