#!/bin/sh
# Cornerman v0.1-dev1 tests: BYOK key vault and the hold-gated second opinion.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# Needs ooRexx 5.3 (with json.cls) and an alchemy checkout (ALCHEMY_REPO_ROOT, exported by autobuild):
#   oorexx_slam_sleeperhold_v0.3 (the hold, slots and MCP broker this extends) and its dependencies:
#   oorexx_logging_v0.7, oorexx_crypto_v0.8.3, oorexx_rexxsql_backend_v0.1.1,
#   oorexx_native_database_backends, runtime_reference_v0.4, oorexx_foreign_runtime_v0.22.6,
#   wire_ui_server_v0.17 (WireUIProtocol.cls).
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
export REXX_PATH="$here:$HOLD:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx$EXTRA${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.3/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.3/native/openssl_direct.bridge.json"
cd "$here" || exit 2

echo "== seal (5 Dec 2026, REQ-00008207)"
(cd tests/opinion && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: expectations unchanged" || { echo "FAIL seal: expectations changed since sealing"; fail=1; }

echo "== second opinion and key vault, against the sealed expectations"
rexx tests/unit_opinion.rex "$W" "$HOLD" "$BRIDGE" > "$W/opinion.out" 2>&1
grep -E '^[VGPCKBR][0-9]{2} ' tests/opinion/expected.txt | cut -c1-3 | sort > "$W/expected.ids"
grep -E '^[VGPCKBR][0-9]{2} PASS$' "$W/opinion.out" | cut -c1-3 | sort > "$W/passed.ids"
if diff "$W/expected.ids" "$W/passed.ids" > /dev/null; then
  echo "PASS second opinion: $(wc -l < "$W/passed.ids" | tr -d ' ') of $(wc -l < "$W/expected.ids" | tr -d ' ') sealed expectations"
else
  echo "FAIL second opinion:"; grep -v ' PASS$' "$W/opinion.out"; fail=1
fi
grep -E '^[VGPCKBR][0-9]{2} (PASS|FAIL)' "$W/opinion.out"

[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
