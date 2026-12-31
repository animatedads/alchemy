#!/bin/sh
# The grounds plugin in the real Cornerman core. sh tests/run_core.sh WORKDIR; needs ALCHEMY_REPO_ROOT; REXXSQL_LIB reuses a built librexxsql.so;
# RULES_PLUGIN names the rules plugin when it is not in packages/ yet. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
set -eu
rules=$(cd "$(dirname "$0")/.." && pwd); W="$1"; mkdir -p "$W/ap"
. "$rules/tests/core_env.sh"
cd "$CM"
timeout -k 5 240 rexx tests/with_crypto.rex "$rules/tests/unit_api.rex" "$W/ap" "$HOLD" "$BRIDGE" "$rules" "$CM" > "$W/api.out" 2>&1 || true
cat "$W/api.out"
if grep -E "^GC[0-9].* FAIL" "$W/api.out"; then echo "unit_api: a test failed"; exit 1; fi
n=$(grep -c -E '^GC(0[1-9]|1[01234]) PASS$' "$W/api.out" || true); [ "$n" -eq 14 ] || { echo "unit_api: $n of 14 PASS"; exit 1; }
grep -q '^PLUGIN GUARD refusals 0$' "$W/api.out" || { echo "unit_api: the plugin guard refused something"; exit 1; }
echo "unit_api: 14 PASS, 0 FAIL"
