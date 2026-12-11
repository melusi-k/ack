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

Two build settings carry the connection, and both are empty in `project.yml`:

| Setting | Becomes Info.plist key |
|---|---|
| `SHOPIFY_SHOP_DOMAIN` | `ShopifyShopDomain` |
| `SHOPIFY_STOREFRONT_TOKEN` | `ShopifyStorefrontToken` |

`StorefrontConfiguration.load()` reads them at launch. When either is missing or empty the app uses
`FixtureStorefrontClient` and labels what it shows as sample data. Set both, for example:

```sh
xcodebuild build -project ack.xcodeproj -scheme Ack \
  SHOPIFY_SHOP_DOMAIN=ackermans-za.myshopify.com \
  SHOPIFY_STOREFRONT_TOKEN=<public storefront token> \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

Neither value belongs in the repository: the domain is public, the token is public-facing but still
belongs to the store's admin, and the repo is the wrong place for either.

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
