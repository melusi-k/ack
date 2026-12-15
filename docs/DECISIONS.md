# Decisions

One entry per decision that changes what the app does or how it ships. Newest first. Each entry
says what was chosen, what was rejected and why, and the condition that would make us revisit it.
An entry is not rewritten when it is superseded: the newer entry says what changed, and the older
one stays as the record of what we thought at the time.

`D-` numbers are assigned once, when an entry is first written. They are a reference, not a date.

Everything before this file was reconstructed on 12 December 2026 from the issues, the pull
requests and the conversations that made the decision. Each entry names its source.

## D-15. The layout holds at the largest text size

15 December 2026.

Four faults found by photographing the app at the largest accessibility text size, none of them
visible at the default size: the tab bar's titles wrapped, collided and spilled out of the bar over
the screen behind it; the department grid cut its names down to "Wo..." and "Co..."; the notice card
covered the pill row; and the size chips wrapped their labels onto four lines and outside the chip.

What changed:

- The tab bar drops its titles at accessibility sizes and keeps the icons, which are the same size at
  every setting. The bar keeps its height, and each title still reaches VoiceOver through the item's
  own label.
- The department grid drops from five columns to two, and a name wraps onto a second line rather than
  being cut.
- The notice is the first item in the feed instead of a card floating over it, so it covers nothing
  at any size.
- The size chips widen from 64 to 150 points at accessibility sizes, so a size wraps inside its chip
  rather than spilling out of it.

Rejected: shrinking the text until it fits, which is the fault rather than the fix, and keeping the
notice floating with a fixed offset above the pills, which only clears them at the size it was
measured at.

Asserted, not only photographed: `testTheLayoutHoldsAtTheLargestTextSize` fails if the bar grows
past 110 points, if two tab items overlap, if a department tile is narrower than 150 points or too
short for its name, if the notice reaches into the pill row, or if the A-List panel is shorter than
200 points at that size.

Revisit if: the reference app turns out to drop its tab titles at large sizes too, which would make
this a match rather than a departure.

## D-14. The home notice clears the wordmark, and a sold-out size keeps its contrast

15 December 2026.

Two faults found in the rolling screenshot pass over build 0.1.500, both on the first screen a
shopper sees, and both fixed in one change.

The floating notice was drawn over the whole home screen, so its card landed on the ACKERMANS
wordmark. It is now anchored to the feed, below the header, so the header is above it in the layout
however tall the reader's text size makes either one; the card's own type and width follow the text
size rather than being fixed at 12pt. Rejected: shrinking the logo or moving the card by a fixed
offset, which only clears it at the size it was measured at.

A size the store cannot sell was drawn as a disabled button. A disabled control is dimmed until its
label stops reading, so the strike through the size was doing all the work. The chip and the
quick-add row now stay at full contrast and ignore the tap in the action instead, with the strike
kept as the second signal, and the label's ratio against its surface is asserted in
`ContrastTests` for both appearances.

Revisit if: the reference app turns out to float its card over the header on purpose, which would
make this a deliberate departure from the target rather than a fix.

## D-13. The repository is public

12 December 2026.

`melusi-k/ack` is a public repository.

Two things forced it, both checked on the live account rather than assumed. On GitHub Free, branch
protection on a private repository is saved but not enforced, so the ruleset was not gating merges
and discipline was doing the work alone. And macOS runner minutes on a private repository bill at
ten times the rate, with no budget or limit set on the account, so running the full pipeline on
every push costs real money in a way that a public repository's minutes do not. Public repositories
get free Actions minutes and a higher concurrency ceiling.

Rejected: staying private on the free plan with an unenforced ruleset, and paying for a plan that
enforces it. Melusi chose public on 11 December 2026.

After the flip the ruleset reads active and enforced on `main`: the five required checks, branches
must be up to date before merging, deletions and force pushes blocked.

Revisit if: the repository ever needs to hold something that cannot be read by the world, such as
store credentials or customer data. It holds none today, and `scripts/check-review-rules.sh` fails
the build if a Storefront token appears in the tree.

## D-12. Nothing merges while a release run is in flight, and a required check is never bypassed

11 December 2026.

A pull request merges only when all five required checks are green on its own head, and nothing
merges to `main` while a release run is in flight.

A push to `main` cancels the release run under its concurrency group, so a merge during a release
leaves the tag pointing at a commit that was never built. And the five checks are the only evidence
the merge has; merging over a cancelled one makes every later green meaningless.

Rejected: merging on a partial green while the macOS pool was cancelling jobs at 34 to 49 minutes
rather than failing them, and re-running a check until it happens to pass. Several pull requests sat
for hours on 11 December for this reason, which was the right outcome.

Revisit if: the runner capacity problem goes away, for example with runners that queue instead of
cancelling. The release-run freeze exists to protect the tag, not to slow work down.

## D-11. A release is a git tag plus a GitHub pre-release, dispatched by hand from `main`

11 December 2026.

A release is a tag on a `main` commit and a GitHub pre-release carrying the unsigned sideload IPA
and its install notes, published by a manual dispatch with a version.

The tag is the thing that means something: it pins a commit and cannot quietly change. A Release on
its own is a page that can be edited or deleted and pins nothing, and a tag has nowhere to hang a
file, so both are needed. The IPA is attached to the pre-release so it sits under the Pre-release
label rather than Latest.

Rejected: a tag alone, a Release alone, and publishing a release on every green push. A release is
the owner's sign-off, so the dispatch is manual. `publish-release` runs only on a dispatch against
`main` with a version, and it validates the IPA's own version and build number before it publishes.

Revisit if: Melusi wants every build published automatically the way `account` does it, which would
move the sign-off to the merge rather than the dispatch.

## D-10. No in-app accounts in this phase; sign-in happens inside the store's checkout

12 December 2026.

The app has no sign-in of its own. The shopper signs in inside the store's checkout sheet, which is
the same wall the website shows. Profile, order history and saved addresses in the app are deferred.

Rejected: building email and password sign-in on the Storefront API. The store is on Shopify's new
customer accounts, and `customerAccessTokenCreate` is legacy-only, so that path does not exist here
at all. Also rejected: holding the checkout back until accounts exist. Guest checkout is off at the
store, so the Facebook, Google or WhatsApp OTP wall inside the sheet is the store's own behaviour,
not a bug in the app.

Revisit if: Ackermans issues a Customer Account API client for the app. In-app order history and
saved addresses need one, and getting it is a conversation with them, not a build.

## D-9. Checkout uses a cart permalink, not a Storefront cart

12 December 2026.

The bag becomes a URL of the form `/cart/<variantId>:<quantity>,...`, and that URL is what opens
checkout.

The bag already lives in the app, nothing is created on Shopify until checkout opens, so there is no
cart object to keep in sync, no new token scope, and no cart lifetime to own. The store's own sale
prices apply at checkout either way.

Rejected: `cartCreate` and a real Storefront cart, which costs write scope on the token and makes us
responsible for updating the cart, handling its expiry and reporting its errors, in exchange for
capability we do not use yet. Both forms of the permalink were verified against the live store
before the builder was written: a single line, and a comma-separated multi-line link whose `/cart.js`
showed both lines and their quantities. A bad segment answers HTTP 410 rather than dropping the
line, so the builder returns no link at all rather than a partial one.

Revisit if: we want discount codes, cart attributes such as a gift note, or buyer prefill. Each of
those needs a real cart and the write scope that comes with it.

## D-8. Checkout is handed off to Shopify Checkout Kit presenting the store's own checkout

12 December 2026.

The app passes a checkout URL to Shopify Checkout Kit, which presents the store's own checkout in a
sheet. Shopify takes the payment, applies tax and creates the order.

Rejected: a payment provider or a checkout form inside the app. The store's checkout already does
payment, tax, receipts and order creation, and anything we built would have to match it and be
re-certified on every store change. Checkout Kit is an open-source Swift package, SPM, iOS 15 or
later, and it carries no plan requirement; the only Plus gate in its documentation is on checkout
branding and UI extensions, which decides how the sheet looks, not whether it can be used.

Revisit if: the package stops being maintained, or a store configuration cannot be reached through a
checkout URL.

## D-7. A collection's identity is the store's own handle

11 December 2026.

`Product` carries the collection handles the store returns for it (`collectionHandles`), and the
catalogue matches the selected handle against that list. The store's handle is the identity from the
query through to the grid, and `ProductCollection` survives only to pick a tile colour.

Rejected: decoding the store's handle into a fixed enum and comparing the two. That is issue #14: the
enum had five cases, so every collection whose handle was spelled otherwise emptied the grid. On the
live store that meant Beauty showed "Nothing to show" with 652 products published.

With it: a collection that is missing from the app's Storefront channel is now a different state
(`collectionUnavailable`) from a collection that is genuinely empty, because telling a shopper the
second when it is the first is a lie.

Revisit if: nothing. This is a defect class, not a trade. If the store's channel disagrees with the
online store about what a collection holds, that is a store question, not a reason to decode handles.

## D-6. There is one navigation source, `ShopNavigation`

11 December 2026.

The department strip and its subcategories come from `ShopNavigation`. Nothing else keeps a second
copy of the nav.

`Sources/Ack/Resources/departments.json` and the `Department`/`DepartmentDirectory` loader were
deleted in the same change that pointed the strip at `ShopNavigation`, so the two cannot fall out of
step.

Rejected: keeping the captured `departments.json` alongside the new mapping and reconciling them by
hand.

Revisit if: never. A second nav list is a defect, not a decision.

## D-5. Navigation comes from the site's own mega nav, and every handle is verified before it ships

11 December 2026.

The pills under the logo are the site's mega nav, in the site's own order and wording, and each one
resolves to a real store collection handle. A handle is verified to return products before its pill
ships.

Rejected: the five invented department names the app shipped with, which is what emptied the grid in
issue #14. Also rejected: shipping a pill that opens an empty shelf. Promotions is out of the row for
that reason, its collection returns no products. Homeware > Sale and Cell & Tech > Gaming and Media
are pages rather than collections, so they have no handle and are dropped.

The nav is read from `ul.m-menu` on the live site, and the handles were matched to the store's own
collection catalogue rather than taken from the nav's hrefs, which are all `/pages/...` and carry no
handle.

Revisit if: the store publishes products to `promotions`, or the nav gains or loses a department. The
mapping is re-read from the site and every handle re-verified against the store.

## D-4. Brand comes from the live storefront, through one token file, and a test enforces it

11 December 2026.

Every colour, type size and logo asset is read from the live storefront, with the file it came from
recorded in `docs/BRAND.md`, and held in `Sources/Ack/Design/BrandTokens.swift`. No view uses a colour
literal: `Tests/AckTests/BrandTokenTests.swift` fails the build if one does. The accent is the brand
green `#00A655`; the red `#A60000` is the sale colour.

Rejected: eyeballing a screenshot or taking values from a third-party brand guide. Rejected too: the
red accent the app shipped with, `AckTheme.accent`, commented as "the Ackermans red from the
store's wordmark". The wordmark is green, and the red the store uses means sale. Three greens appear
in the site's own files; `#00A655` is picked because it is the value in the artwork and in the CSS
design system, and the other two are recorded in `docs/BRAND.md`.

Also deferred: bundling Roboto, which is a third-party asset and needs the owner's approval, so the
tokens use the system font at the brand's sizes and weights.

Revisit if: the owner approves bundling Roboto, or prefers green primary buttons over the theme's own
black button token. Both are one-line changes in `BrandTokens`.

## D-3. The app is pinned to light appearance for the pilot

11 December 2026.

`project.yml` sets `UIUserInterfaceStyle: Light` for the whole app.

The storefront is a light shop and the brand reads as it does there. The wordmark also has no
dark-surface variant: the site publishes no white or knockout logo, so a dark screen would need
artwork that does not exist. `BrandTokens` already carries the dark scheme read from the site, so the
values are not the missing part.

Rejected: following the system into dark for the pilot, which would mean designing and checking every
screen twice before the screens are finished.

Revisit if: the owner wants dark. It starts by removing this key and doing a screen pass.

## D-2. Products come before home blocks in the build order

11 December 2026.

The order is catalogue, search, product detail, bag, then the home screen.

The home screen is the most expensive screen to build and the least useful before there is a product
to open from it. The same storefront work serves the catalogue, so building it first feeds everything
after it.

Rejected: building the home feed first because it is the first screen a shopper sees. It would have
been a shell over content that could not yet open anything.

Revisit if: the pilot needs to look finished before it can be used, which would change the order of
the last two.

## D-1. The app owns its content pieces and banners, not Shopify metaobjects

11 December 2026.

Content pieces, banners, tiles and promo cards are captured from the site and shipped inside the app.
Products, collections and menus still come from the Storefront API.

About half of the home page cannot come from the Storefront API at all: a banner, a tile or an
announcement bar is a theme section setting, and the API has no sections endpoint. A metaobject would
only cover what the store's team chose to enter into a new definition, and the blocks the API cannot
serve would still need capturing.

Rejected: a `home_block` metaobject now. It needs a definition in the store's admin that does not
exist, and it would not remove the capture for the rest.

The cost is recorded: a banner change needs an app release, and a captured price goes stale, which is
why no heading may carry a price and a test enforces that. The block model and the one-method content
source interface stay, and `MetaobjectHomeContentSource` is written and tested against a recorded
response, so switching to a metaobject later is one line in the view's initialiser and no rewrite.

Revisit if: the store's team will own a metaobject definition and keeping the capture current becomes
the bigger cost.
