# Storefront

The app reads the shop through the Shopify Storefront GraphQL API. Nothing else in the app talks to
the network, and no screen holds a token or a URL of its own.

## The contract

`Sources/Ack/Services/StorefrontClient.swift` defines one protocol:

```swift
protocol StorefrontClient: Sendable {
    func collections(first: Int) async throws -> [StorefrontCollection]
    func products(inCollection handle: String?, first: Int, after: String?) async throws -> ProductPage
}
```

Two types implement it:

- `ShopifyStorefrontClient` sends the documents in `StorefrontQueries.swift` to
  `https://<shop domain>/api/<version>/graphql.json` with the public Storefront access token.
- `FixtureStorefrontClient` answers from `Product.fixtureCatalogue` with the same pagination shape
  and never touches the network.

Every screen, and every test of the flow, is written against the protocol. Connecting the real store
is therefore a change of configuration, not a rewrite.

## Connecting the store

The connection is two build settings, read through the generated Info.plist keys
`ShopifyShopDomain` and `ShopifyStorefrontToken`:

- `Config/Storefront.xcconfig` is committed and is the template. It sets the public shop domain and
  leaves the token empty, so a clean checkout builds the fixture catalogue. It also optionally
  includes `Config/Storefront.local.xcconfig`, which is gitignored.
- `Config/Storefront.local.xcconfig` carries the token. It is written by
  `scripts/generate-storefront-config.sh`, either locally or in CI, and is never committed.
  `Config/.gitignore` keeps it out of the tree.

For a local or device build that reads the live store:

```sh
SHOPIFY_STOREFRONT_TOKEN=<storefront token> SHOPIFY_SHOP_DOMAIN=ackermans-za.myshopify.com \
  bash scripts/generate-storefront-config.sh
xcodegen generate
```

In CI the same script runs before the project is generated, with `SHOPIFY_STOREFRONT_TOKEN` supplied
from repository configuration. With no token set it removes the local file and the build uses the
fixture.

**The token never goes into a tracked file.** `scripts/check-review-rules.sh` fails the run if a
non-empty `SHOPIFY_STOREFRONT_TOKEN` appears anywhere in the tree, and that check has no baseline:
the first committed token is a red build. The domain is public and lives in the template.

The token is created in the store's admin under **Apps and sales channels → Develop apps**, with the
unauthenticated Storefront API scopes. The app only needs read access to products, collections and
inventory.

## What the fixture cannot exercise

The fixture proves the flow, the decoding and the failure states. It cannot prove anything about the
real shop, and these are the gaps to check the moment the token exists:

- **Pagination against real cursors.** The fixture's cursor is an index; Shopify's is an opaque
  base64 cursor and the last page may still report a cursor with `hasNextPage: false`.
- **The real collection set.** The fixture has the four departments the app models. The store may
  file products under more collections, or under handles that differ from `womenswear`, `menswear`,
  `kids` and `homeware`; anything else lands in `.other` with a neutral tile.
- **Stock semantics.** `availableForSale` and `quantityAvailable` on the live store reflect real
  inventory, may be null, and can change between two requests. The fixture's numbers are fixed.
- **Variant option names.** The decoder looks for an option named `Size`. A store that calls it
  `size`, `Shoe size` or puts sizes only in variant titles will produce products with no sizes.
- **Currency.** The client drops anything not priced in ZAR. If the store's presentment currency is
  not ZAR, every product disappears and that is the first thing to check.
- **Images.** The fixture has no image URLs, so the product tiles are placeholders. The real CDN
  URLs, their aspect ratios and their caching behaviour are untested here.
- **Errors and rate limits.** Storefront throttling, GraphQL `errors` payloads and partial responses
  are not modelled: the client treats a body it cannot decode as a decoding failure.
- **Descriptions and copy.** Fixture copy is written by the app, not the store.
- **Checkout.** Nothing here reads or creates a checkout, so the store's checkout configuration,
  the currency it would charge in, and the handoff URL are all still unverified.

## Search

The Search tab asks the store; it does not filter a page that already came back.

- `StorefrontClient.searchProducts(text:filter:first:after:)` sends `SearchProducts` across the shop,
  or `CollectionSearchProducts` inside one collection when the filter names one, so the collection is
  a filter the store applies.
- The words, `available_for_sale:true` and `variants.price:>=`/`<=` go to the store as its own search
  syntax; the order goes as `sortKey` and `reverse` (`PRICE`, or `RELEVANCE` when there are words).
- Size is the one part that cannot go to the store: the product query has no term meaning "a variant
  of this size that is in stock". A size is checked on what comes back, in `Product.hasStock(in:)`,
  which matches only an available variant of that size. A size-filtered search therefore asks for 60
  products instead of 24, and the screen says how many the size was checked against.
- A filter with no words is a search; an empty box with no filter is not, and sends no request.
- A result row only draws a thumbnail the store returned. A product with no image gets no thumbnail,
  because a grey tile where a photo should be reads as a failed image rather than a missing one.
