#!/bin/sh
# Sleeper Hold v0.5 tests. Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# Needs ooRexx 5.3 and an alchemy checkout (ALCHEMY_REPO_ROOT, exported by autobuild):
#   oorexx_logging_v0.7, oorexx_crypto_v0.8.3, oorexx_rexxsql_backend_v0.1.1,
#   oorexx_native_database_backends, runtime_reference_v0.4, oorexx_foreign_runtime_v0.22.6,
#   wire_ui_server_v0.17 (WireUIProtocol.cls, the MCP broker result; WIREUI_SRC overrides).
# librexxsql.so is built with oorexx_rexxsql_backend's tools/build_rexxsql.sh (gcc, make,
# SQLite 3 headers), as that package's own tests do; set REXXSQL_LIB to reuse a built one.
here=$(cd "$(dirname "$0")/.." && pwd)
root=${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}
P="$root/packages"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
fail=0
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
export REXX_PATH="$here:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.3/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.3/native/openssl_direct.bridge.json"
cd "$here" || exit 2

echo "== unit checks"
rexx tests/unit.rex || fail=1
rexx tests/unit_context.rex || fail=1
rexx tests/unit_slots.rex "$W" "$BRIDGE" || fail=1
rexx tests/unit_mcp.rex "$W" "$BRIDGE" || fail=1

echo "== widened claims (v0.4, REQ-00012383; W01-W06 sealed 21 Dec 2026, REQ-00013637)"
(cd tests/widen && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: widen cases and expectations unchanged" || { echo "FAIL seal: widen cases changed since sealing"; fail=1; }
rexx tests/unit_widen.rex || fail=1
echo "== widening by quantifier (v0.5; Q01-Q07 sealed 21 Dec 2026, REQ-00013657)"
(cd tests/widen_q && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: quantifier cases and expectations unchanged" || { echo "FAIL seal: quantifier cases changed since sealing"; fail=1; }
rexx tests/unit_widen_q.rex || fail=1

echo "== fact guard battery (sealed 29 Nov 2026)"
mkdir "$W/fg"
fg=$(rexx factguard/tests/test_factguard.rex "$here/factguard" "$BRIDGE" "$W/fg" 2>&1)
echo "$fg" | tail -1
echo "$fg" | grep -q "FACTGUARD TEST: 34 passed, 0 failed" && echo "PASS fact guard: 34 of 34" || { echo "FAIL fact guard"; echo "$fg" | grep -i fail; fail=1; }

echo "== lost-thread fixture (sealed 5 Dec 2026, REQ-00008199)"
(cd tests/lost_threads && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: fixture and expectations unchanged" || { echo "FAIL seal: fixture changed since sealing"; fail=1; }
rexx sleeperhold_threads.rex tests/lost_threads db="$W/threads.sqlite" bridge="$BRIDGE" fresh quiet > "$W/threads.out" 2>&1
grep -E '^[TR][0-9]{2} ' "$W/threads.out" > "$W/threads.got"
grep -v '^#' tests/lost_threads/expected.txt > "$W/threads.exp"
if diff "$W/threads.exp" "$W/threads.got" > "$W/threads.diff"; then echo "PASS lost threads: $(wc -l < "$W/threads.got" | tr -d ' ') of $(wc -l < "$W/threads.exp" | tr -d ' ') sealed lines"; else echo "FAIL lost threads:"; cat "$W/threads.diff" "$W/threads.out"; fail=1; fi

echo "== test-2 replay (Haiku, 29 Nov 2026)"
out=$(rexx sleeperhold.rex tests/test2_haiku quiet through db="$W/t2.sqlite" bridge="$BRIDGE" 2>&1)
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
echo "$out" | grep -q "FACTS inject F1 F2 level 1 (CONFUSION)" && echo "PASS replay: the fact guard catches Haiku's ICD 203 range given as PHIA (F1 F2, level 1)" || { echo "FAIL replay: no CONFUSION injection"; fail=1; }
echo "$out" | grep -q "FACTS inject F1 F2 level 2" && echo "PASS replay: a repeated conflict escalates to level 2" || { echo "FAIL replay: no level-2 injection"; fail=1; }

echo "== context and cost"
ctx=$(rexx sleeperhold_context.rex tests/test2_haiku tenant=T-test quiet db="$W/ctx.sqlite" bridge="$BRIDGE" 2>&1)
cchk() { echo "$ctx" | grep -q -- "$1" && echo "PASS context: $2" || { echo "FAIL context: $2"; fail=1; }; }
cchk "Policy block hash constant across 8 requests: 1" "policy cache key never moves"
cchk "Session block hash constant across 8 requests: 1" "session cache key never moves"
li=$(echo "$ctx" | sed -n 's/^Input tokens, all requests: ledger \([0-9]*\) | transcript \([0-9]*\)$/\1 \2/p')
set -- $li
[ -n "$1" ] && [ "$1" -lt "$2" ] && echo "PASS context: ledger input ($1) below transcript input ($2)" || { echo "FAIL context: ledger vs transcript input"; echo "$ctx"; fail=1; }
lc=$(echo "$ctx" | sed -n 's/^Cost (USD): ledger, cached \([0-9.]*\) .*/\1/p'); tc=$(echo "$ctx" | sed -n 's/^Cost (USD): transcript, cached \([0-9.]*\) .*/\1/p')
awk "BEGIN{exit !($lc < $tc)}" && echo "PASS context: cached ledger run ($lc) cheaper than cached transcript run ($tc)" || { echo "FAIL context: costs $lc vs $tc"; fail=1; }
rm -rf tests/test2_haiku/context tests/test2_haiku/ledger.txt tests/test2_haiku/fork.txt tests/test2_haiku/challenge_*.txt
[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
