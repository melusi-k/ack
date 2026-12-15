# Docs index

| Document | What it covers |
|---|---|
| [PRD-001: Ackermans iOS MVP](PRDS/PRD-001-ackermans-ios-mvp.md) | The owner's MVP scope: catalogue, search, product detail, cart, checkout, accounts, inventory sync and the technical requirements. |
| [Build foundation](BUILD_FOUNDATION.md) | What the bootstrap contains, the decisions taken to get it green, and what is deliberately not built yet. |
| [Release policy](RELEASES.md) | When a release is published, how versions are chosen, and how an owed release is tracked and paid. |
| [Storefront](STOREFRONT.md) | The Storefront API contract, how to connect the real shop, and what the fixture catalogue cannot exercise. |
| [Decisions](DECISIONS.md) | The running decision log: one entry per decision, newest first, with what was rejected and why and what would make us revisit it. |
| [Repository rules](../AGENTS.md) | Engineering, concurrency, accessibility and delivery rules for this repo. |

Product decisions that change scope are recorded in the decision log and against the PRD they amend. CI behaviour lives in `.github/workflows/`; the review rules that CI enforces are in `scripts/check-review-rules.sh` with their baseline beside it.
