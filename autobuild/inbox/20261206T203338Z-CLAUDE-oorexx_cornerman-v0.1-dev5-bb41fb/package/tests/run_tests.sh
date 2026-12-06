#!/bin/sh
# Cornerman v0.1-dev5 tests. Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#   second opinion and key vault (34, sealed REQ-00008207)
#   e-mail one-time-link sign-in S01-S14 and grid contracts G01-G19 (33, sealed REQ-00008221)
#   corporate policy, residency and tenant move P/A/R/U/Z/T (34, sealed REQ-00008237)
#   Sovereign Fronted F01-F21 (21, sealed REQ-00008243); needs oorexx_spreadsheet_intentions (src), unzip and zip
#   C8 OAuth for MCP clients O01-O21 (21, sealed REQ-00008283); needs oorexx_callback_auth (src) and oorexx_crypto_auth (src)
# Needs ooRexx 5.3 (with json.cls), tar, and an alchemy checkout (ALCHEMY_REPO_ROOT, exported by autobuild):
#   oorexx_slam_sleeperhold_v0.3 and its dependencies: oorexx_logging_v0.7, oorexx_crypto_v0.8.3,
#   oorexx_rexxsql_backend_v0.1.1, oorexx_native_database_backends, runtime_reference_v0.4,
#   oorexx_foreign_runtime_v0.22.6, wire_ui_server_v0.17 (WireUIProtocol.cls).
# librexxsql.so is built with oorexx_rexxsql_backend's tools/build_rexxsql.sh; set REXXSQL_LIB to reuse one.
# Overrides for a local run: WIREUI_SRC (WireUIProtocol.cls dir), JSON_CLS_DIR (json.cls dir).
here=$(cd "$(dirname "$0")/.." && pwd)
root=${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}
P="$root/packages"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
fail=0
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
export REXX_PATH="$here:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx$EXTRA${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.3/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.3/native/openssl_direct.bridge.json"
cd "$here" || exit 2

echo "== seals"
for d in opinion signin policy fronted oauth; do
  (cd tests/$d && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: tests/$d unchanged" || { echo "FAIL seal: tests/$d changed since sealing"; fail=1; }
done

# check IDPATTERN EXPECTEDFILE OUTFILE LABEL
check() {
  grep -E "^$1 " "$2" | cut -c1-3 | sort > "$W/e.ids"
  grep -E "^$1 PASS$" "$3" | cut -c1-3 | sort > "$W/p.ids"
  if diff "$W/e.ids" "$W/p.ids" > /dev/null; then
    echo "PASS $4: $(wc -l < "$W/p.ids" | tr -d ' ') of $(wc -l < "$W/e.ids" | tr -d ' ') sealed expectations"
  else
    echo "FAIL $4:"; grep -v ' PASS$' "$3"; fail=1
  fi
}

echo "== second opinion and key vault"
mkdir "$W/op"; rexx tests/unit_opinion.rex "$W/op" "$HOLD" "$BRIDGE" > "$W/opinion.out" 2>&1
check '[VGPCKBR][0-9]{2}' tests/opinion/expected.txt "$W/opinion.out" "second opinion"

echo "== sign-in"
mkdir "$W/si"; rexx tests/unit_signin.rex "$W/si" > "$W/signin.out" 2>&1
check 'S[0-9]{2}' tests/signin/expected.txt "$W/signin.out" "sign-in"

echo "== grid contracts"
mkdir "$W/gr"; rexx tests/unit_grid.rex "$W/gr" "$HOLD" "$BRIDGE" > "$W/grid.out" 2>&1
check 'G[0-9]{2}' tests/signin/expected.txt "$W/grid.out" "grid contracts"

echo "== corporate policy, residency, tenant move"
mkdir "$W/po"; rexx tests/unit_policy.rex "$W/po" "$HOLD" "$BRIDGE" > "$W/policy.out" 2>&1
check '[PARUZT][0-9]{2}' tests/policy/expected.txt "$W/policy.out" "policy and residency"

echo "== Sovereign Fronted"
mkdir "$W/fr"; rexx tests/unit_fronted.rex "$W/fr" "$HOLD" "$BRIDGE" > "$W/fronted.out" 2>&1
check 'F[0-9]{2}' tests/fronted/expected.txt "$W/fronted.out" "Sovereign Fronted"

echo "== C8 OAuth for MCP clients"
mkdir "$W/oa"; rexx tests/unit_oauth.rex "$W/oa" "$HOLD" "$BRIDGE" > "$W/oauth.out" 2>&1
check 'O[0-9]{2}' tests/oauth/expected.txt "$W/oauth.out" "OAuth for MCP clients"

cat "$W/signin.out" "$W/grid.out" "$W/policy.out" "$W/fronted.out" "$W/oauth.out" | grep -E '^[SGPARUZTFO][0-9]{2} (PASS|FAIL)'
[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
