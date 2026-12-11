# Proposal: a block-built home screen

Status: proposal, no code. Written 11 December 2026 from the live home page at
<https://www.ackermans.co.za/> (23 `shopify-section` wrappers, read from the served HTML).

The question this answers: the store's landing page is a stack of blocks, and the app should
feel like the same shop. Can the app render that stack, and what drives each block?

Short answer: **half of it is available through the Storefront API and half of it is not.**
Everything that is a collection, a product list or a menu can be read today. Everything that
is a banner, a tile, a promo card or the announcement bar is a theme setting, and the
Storefront API has no way to read a section or a section setting. Those need either a
metaobject the merchant maintains, or an app-side layout file.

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

## The bridge, if we want the banners

Two honest options, in order of preference:

1. **A metaobject type the merchant maintains**, for example `home_block` with fields
   `kind` (hero, tile, promo), `heading`, `image`, `link`, `position`, `active`. The app reads
   it with `metaobjects(type: "home_block", first: n)` — documented for "merchant-defined or
   app-defined content like size charts, product highlights, or custom sections" — and renders
   the blocks in `position` order. It needs the `unauthenticated_read_metaobjects` scope on the
   storefront token and someone to keep the entries current.
2. **An app-side layout file** that names collections and handles, shipped with the app, with
   the artwork bundled as assets. Cheap, no store access needed, but a content change means an
   app release, which is not how a retailer merchandises.

Metafields on the shop (`shop.metafields`) are the third possibility and are worse than a
metaobject for a list of blocks: a metafield is a single value, so the whole layout becomes one
JSON blob that is hard to edit and impossible to schedule.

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

First version, in order, kept to what a shopper needs:

1. `hero` — one, from the first live banner.
2. `categoryStrip` — the trending categories, driven by collections the app already has.
3. `productCarousel` — new arrivals.
4. `promoCard` — one, the seasonal shop.
5. `productCarousel` — the essentials.

That is four of the page's block kinds and five blocks, and every one of them is data the
Storefront API can serve today except the two images, which can start as bundled assets and
move to a metaobject when the merchant wants to change them without a release.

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

- The home screen is **not** a mirror of the web page. It is a stack of five blocks, four of
  which are collection-driven and available today.
- Any block that is a banner needs either a metaobject the merchant keeps or an asset in the
  app. Pick one before designing the screen, because it decides whether marketing can change
  the home page without an app release.
- Everything else on the page that is a promotion, a popup or a web navigation affordance is
  out of scope.
