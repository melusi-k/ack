#!/bin/bash
# Advisory ratchet for the mechanical rules in AGENTS.md. A rule fails only when its hit
# count exceeds the baseline in scripts/review-rules-baseline.txt, so existing hits never
# turn CI red but new violations do not land.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BASELINE="scripts/review-rules-baseline.txt"
FAILED=0

check_rule() {
  local name="$1" pattern="$2" scope="$3" hits allowed
  hits="$(grep -rInE "$pattern" "$scope" 2>/dev/null | wc -l | tr -d ' ')"
  allowed="$(awk -v rule="$name" '$1 == rule { print $2 }' "$BASELINE" | head -1)"
  allowed="${allowed:-0}"
  if [ "$hits" -gt "$allowed" ]; then
    echo "FAIL $name: $hits hit(s), baseline allows $allowed"
    grep -rInE "$pattern" "$scope" 2>/dev/null | head -20
    FAILED=1
  else
    echo "ok   $name: $hits hit(s), baseline allows $allowed"
  fi
}

check_rule deprecated-navigation-view 'NavigationView\(' Sources
check_rule deprecated-foreground-color '\.foregroundColor\(' Sources
check_rule deprecated-corner-radius '\.cornerRadius\(' Sources
check_rule negated-expectation '#(expect|require)\(!' Tests/AckTests
check_rule wall-clock-test-wait 'Task\.sleep\(' Tests/AckTests

# The Storefront access token must never be committed. It is generated from repository
# configuration at build time into a gitignored file; the committed xcconfig keeps the key with no
# value. This check has no baseline: the first committed token fails the run.
# Markdown is skipped: docs show the variable with a placeholder value, which is not a secret.
if grep -rInE '^[[:space:]]*SHOPIFY_STOREFRONT_TOKEN[[:space:]]*=[[:space:]]*[^[:space:]]' \
    --exclude-dir=.git --exclude-dir=.build --exclude-dir=DerivedData --exclude='*.md' . 2>/dev/null \
    | grep -v 'Storefront.local.xcconfig' ; then
  echo "FAIL storefront-token-committed: a non-empty SHOPIFY_STOREFRONT_TOKEN appears in a tracked file" >&2
  FAILED=1
else
  echo "ok   storefront-token-committed: no non-empty token in the tree"
fi

if [ "$FAILED" -ne 0 ]; then
  echo "Review rules failed. Fix the code; do not raise the baseline to get green." >&2
fi

exit "$FAILED"
