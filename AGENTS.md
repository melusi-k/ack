# Repository engineering rules

## Product and scope
- The product name is `ack`. It is an iOS app for Ackermans, built on the storefront of www.ackermans.co.za (Shopify).
- `docs/PRDS/PRD-001-ackermans-ios-mvp.md` is the owner's MVP scope. Do not widen it on your own.
- The app reads the live storefront through the Shopify Storefront API. It does not scrape the website, and it does not hold admin or private-app credentials.
- Guest browsing and the local bag work without an account. Checkout, customer accounts and inventory polling are in the PRD; build them against it, not ahead of it.

## Architecture
- SwiftUI is the presentation layer. Keep pricing, bag totals and decoding rules in small, independently testable types, not in views.
- Money is `Decimal` and carries its currency. Never use binary floating point for a price or a total.
- Prices arrive from Shopify as decimal strings; parse them with a POSIX locale and never with a locale that uses a comma decimal separator.
- No third-party dependencies without the owner's approval.
- `project.yml` is the source of truth. Generate the project with XcodeGen; never hand-edit `ack.xcodeproj`.

## Swift and concurrency
- Swift 6 language mode with complete strict-concurrency checking.
- Shared app state is an `@Observable` type isolated to the main actor. Keep it small and typed.
- Prefer value types, `async`/`await` and explicit dependency boundaries. No GCD.
- No force unwraps or force `try` in app code.

## UI and accessibility
- Native SwiftUI controls and navigation only.
- Support Dynamic Type, VoiceOver labels and roles, semantic colours for light and dark, safe areas and accessible target sizes.
- Never communicate status by colour alone.
- Every screen needs an honest empty, loading and failure state. Do not show invented products, prices or stock.

## Testing and delivery
- Use Swift Testing for unit tests and XCUITest for critical journeys.
- Test bag arithmetic, price parsing, catalogue filtering and every decoding path that touches Shopify payloads.
- A test must fail when the behaviour it names is removed. Do not assert a constant back at itself.
- Do not weaken, skip or retry tests to get a green check.
- Record results against the exact commit or PR head. A green run on an earlier commit is not evidence for a later head.
- Do not commit signing credentials, provisioning profiles, tokens, store exports or user data.
- Never change branch protection, rulesets or merge policy without explicit authorisation.
- Never merge a pull request without the owner's authorisation.

## Review rules enforced by CI
`scripts/check-review-rules.sh` fails a change that adds a hit above the baseline in `scripts/review-rules-baseline.txt`: deprecated `NavigationView`, `.foregroundColor(`, `.cornerRadius(`, negated `#expect`/`#require`, and wall-clock `Task.sleep` in unit tests. Fix the code; do not raise the baseline to get green.
