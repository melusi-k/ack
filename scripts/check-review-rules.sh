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

if [ "$FAILED" -ne 0 ]; then
  echo "Review rules failed. Fix the code; do not raise the baseline to get green." >&2
fi

exit "$FAILED"
