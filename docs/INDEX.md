# Docs index

| Document | What it covers |
|---|---|
| [PRD-001: Ackermans iOS MVP](PRDS/PRD-001-ackermans-ios-mvp.md) | The owner's MVP scope: catalogue, search, product detail, cart, checkout, accounts, inventory sync and the technical requirements. |
| [Build foundation](BUILD_FOUNDATION.md) | What the bootstrap contains, the decisions taken to get it green, and what is deliberately not built yet. |
| [Repository rules](../AGENTS.md) | Engineering, concurrency, accessibility and delivery rules for this repo. |

Product decisions that change scope are recorded against the PRD they amend. CI behaviour lives in `.github/workflows/`; the review rules that CI enforces are in `scripts/check-review-rules.sh` with their baseline beside it.
