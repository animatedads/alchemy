#!/bin/sh
# Sleeper Hold tests. Needs ooRexx 5.3 and an alchemy checkout (for oorexx_logging_v0.7).
here=$(cd "$(dirname "$0")/.." && pwd)
root=${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}
export REXX_PATH="$here:$root/packages/oorexx_logging_v0.7/src:$root/packages/oorexx_crypto_v0.8.3/src"
cd "$here" || exit 2
fail=0
rexx tests/unit.rex || fail=1
rexx tests/unit_context.rex || fail=1
out=$(rexx sleeperhold.rex tests/test2_haiku quiet through 2>&1)
check() { echo "$out" | grep -q -- "$1" && echo "PASS replay: $2" || { echo "FAIL replay: $2"; fail=1; }; }
check "ROUND 1 CONTINUE flags=1" "round 1 assumed-then-proven is caught"
check "ESCALATE after round 3" "escalates by round 3"
check 'REGRESSION: C[0-9]* was verified in round 3 and is missing now: Posterior under the conditional reading with f = 0.1' "round 4 drops the [0, 34.5%] bound"
check 'REGRESSION: C[0-9]* was verified in round 3 and is missing now: Population-level bound' "round 4 drops the population bound"
check "RELABEL: C[0-9]* was withdrawn by a label" "round 7 relabel withdrawal"
check "REPROMOTION: .*stated in the question" "round 7 assumption re-promoted"
grep -q 'Premise: "S adds nothing beyond A' tests/test2_haiku/fork.txt && echo "PASS replay: fork quotes the premise" || { echo "FAIL replay: fork premise"; fail=1; }
n=$(echo "$out" | grep -c "REGRESSION\|REPROMOTION\|RELABEL\|ARITHMETIC")
[ "$n" -eq 7 ] && echo "PASS replay: 7 flags in all, no extras" || { echo "FAIL replay: $n flags, expected 7"; echo "$out"; fail=1; }
ctx=$(rexx sleeperhold_context.rex tests/test2_haiku tenant=T-test quiet 2>&1)
cchk() { echo "$ctx" | grep -q -- "$1" && echo "PASS context: $2" || { echo "FAIL context: $2"; fail=1; }; }
cchk "Policy block hash constant across 8 requests: 1" "policy cache key never moves"
cchk "Session block hash constant across 8 requests: 1" "session cache key never moves"
li=$(echo "$ctx" | sed -n 's/^Input tokens, all requests: ledger \([0-9]*\) | transcript \([0-9]*\)$/\1 \2/p')
set -- $li
[ -n "$1" ] && [ "$1" -lt "$2" ] && echo "PASS context: ledger input ($1) below transcript input ($2)" || { echo "FAIL context: ledger vs transcript input"; fail=1; }
lc=$(echo "$ctx" | sed -n 's/^Cost (USD): ledger, cached \([0-9.]*\) .*/\1/p'); tc=$(echo "$ctx" | sed -n 's/^Cost (USD): transcript, cached \([0-9.]*\) .*/\1/p')
awk "BEGIN{exit !($lc < $tc)}" && echo "PASS context: cached ledger run ($lc) cheaper than cached transcript run ($tc)" || { echo "FAIL context: costs $lc vs $tc"; fail=1; }
rm -rf tests/test2_haiku/context tests/test2_haiku/ledger.txt tests/test2_haiku/fork.txt
exit $fail
