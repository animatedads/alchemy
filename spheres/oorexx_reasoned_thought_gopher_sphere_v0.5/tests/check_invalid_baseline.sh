#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
baseline="$ALCHEMY_REPO_ROOT/packages/oorexx_reasoned_thought_v0.1/src"
[ -f "$baseline/EvidenceCombiner.cls" ]
printf '%s  %s\n' '36c07a702e67fb06a1dd7498eb908e72d633fb17fa031aa2ab75050c54547a21' "$baseline/EvidenceCombiner.cls" | sha256sum --check --quiet
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT HUP INT TERM
set +e
REXX_PATH="$baseline" rexx "$root/tests/test_invalid_derivation_gpt6.rex" > "$tmp" 2>&1
rc=$?
set -e
cat "$tmp"
[ "$rc" = 1 ]
grep -Fxq 'PASS both graphs rejected' "$tmp"
grep -Fxq 'PASS fail closed' "$tmp"
grep -Fxq 'FAIL different rejected inputs are distinguishable' "$tmp"
[ "$(grep -c '^PASS ' "$tmp")" = 2 ]
[ "$(grep -c '^FAIL ' "$tmp")" = 1 ]
echo 'ACCEPTED V0.1 NEGATIVE CONTROL PASS (expected collision reproduced; candidate not executed here)'
