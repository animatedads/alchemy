#!/bin/sh
# The rules plugin in the real Cornerman core (oorexx_cornerman v0.1-dev43): BR24 and BR25.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. The environment is Cornerman's own.
# sh tests/run_core.sh WORKDIR   needs ALCHEMY_REPO_ROOT; REXXSQL_LIB reuses a built librexxsql.so.
set -eu
rules=$(cd "$(dirname "$0")/.." && pwd)
W="$1"; mkdir -p "$W"
. "$rules/tests/core_env.sh"
cd "$CM"
mkdir -p "$W/rc"
rexx tests/with_crypto.rex "$rules/tests/unit_core.rex" "$W/rc" "$HOLD" "$BRIDGE" "$rules" "$CM" > "$W/core.out" 2>&1 || true
cat "$W/core.out"
if grep -E "^[A-Z][A-Z][0-9].* FAIL" "$W/core.out"; then echo "core: a test failed"; exit 1; fi
n=$(grep -c -E '^(BR2[45]|MC0[12]|DP2[78]|GW17|MT02|CO05|KC13|EX09|BK08|WD07) PASS$' "$W/core.out" || true)
[ "$n" -eq 13 ] || { echo "unit_core: $n of 13 PASS"; exit 1; }
grep -q '^PLUGIN GUARD refusals 0$' "$W/core.out" || { echo "unit_core: the plugin guard refused something"; exit 1; }
rexx tests/with_crypto.rex "$rules/tests/time_gateway.rex" | grep -E "^(TIME|FAIL)" | tee "$W/time.out"; grep -q "^TIME" "$W/time.out"
echo "unit_core: 13 PASS, 0 FAIL"
mkdir -p "$W/do"
rexx tests/with_crypto.rex "$rules/tests/unit_doors.rex" "$W/do" "$HOLD" "$BRIDGE" "$rules" "$CM" > "$W/doors.out" 2>&1 || true
cat "$W/doors.out"
if grep -E "^[A-Z][A-Z][0-9].* FAIL" "$W/doors.out"; then echo "doors: a test failed"; exit 1; fi
n=$(grep -c -E '^DO[01][0-9] PASS$' "$W/doors.out" || true)
[ "$n" -eq 13 ] || { echo "unit_doors: $n of 13 PASS"; exit 1; }
grep -q '^PLUGIN GUARD refusals 0$' "$W/doors.out" || { echo "unit_doors: the plugin guard refused something"; exit 1; }
mkdir -p "$W/lv"
rexx tests/with_crypto.rex "$rules/tests/unit_live.rex" "$W/lv" "$HOLD" "$BRIDGE" "$rules" "$CM" > "$W/live.out" 2>&1 || true
cat "$W/live.out"
if grep -E "^[A-Z][A-Z][0-9].* FAIL" "$W/live.out"; then echo "live: a test failed"; exit 1; fi
n=$(grep -c -E '^LV0[1-7] PASS$' "$W/live.out" || true)
[ "$n" -eq 7 ] || { echo "unit_live: $n of 7 PASS"; exit 1; }
grep -q '^PLUGIN GUARD refusals 0$' "$W/live.out" || { echo "unit_live: the plugin guard refused something"; exit 1; }
echo "unit_core: 13 PASS, 0 FAIL; unit_doors: 13 PASS, 0 FAIL; unit_live: 7 PASS, 0 FAIL"
