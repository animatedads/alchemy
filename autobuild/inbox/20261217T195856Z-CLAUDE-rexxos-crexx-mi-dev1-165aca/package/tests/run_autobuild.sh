#!/usr/bin/env bash
# run_autobuild.sh -- qualification of the cREXX MI (rexxos_crexx_mi dev1) against the estate's own ooRexx code.
#   1. the package's files against SHA256SUMS;
#   2. XTP dev38's core, built by the grid emulator's own bin/grid-xtp-native, in this run's work folder;
#   3. build.sh: the cREXX MI from the frozen cREXX source (cdeee3f, ~/Downloads, SHA-256 checked);
#   4. osslcrypto against the RFC 4231 (HMAC-SHA-512) and RFC 8439 (ChaCha20) vectors;
#   5. the Queue Fabric XTP seal: cREXX byte-identical to the ooRexx QueueXTPCrypto seal of the same inputs;
#   6. standby_crexx.scn: ooRexx live killed at step 5 of 40, the cREXX backup takes over, every block once;
#   7. standby_crexx_twice.scn: then the cREXX live killed at step 15, an ooRexx backup takes over, every block once.
# The scenarios run on the grid emulator named by GRID_EMULATOR (default rexxos_grid_emulator_v0.1-dev49) through
# tests/bin/rexx-or-crexx-mi (REXX_BIN), which starts MI4 as the cREXX MI.  Nothing is written in the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
EMU="$P/${GRID_EMULATOR:-rexxos_grid_emulator_v0.1-dev49}"
log() { echo "$(date -u +%H:%M:%S) CREXX-MI $*"; }
fail() { echo "$(date -u +%H:%M:%S) CREXX-MI FAIL $*"; exit 1; }
log "== 1. package files"
sha256sum -c --quiet SHA256SUMS && log "SHA256SUMS ok"
[ -d "$EMU" ] || fail "needs $EMU"
REAL="$(command -v rexx)" || fail "needs ooRexx (rexx on PATH)"
export GRID_REAL_REXX="$REAL"
export OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(cd "$(dirname "$(readlink -f "$REAL")")/.." && pwd)/include}"
W="$(mktemp -d "${TMPDIR:-/tmp}/crexx_mi.XXXXXX")"
trap 'pkill -9 -f "$W/" 2>/dev/null || true; pkill -9 -f "$EMU/bin/mi-process.rex" 2>/dev/null || true; rm -rf "$W"' EXIT
log "== 2. XTP dev38 core (the grid emulator's bin/grid-xtp-native, in $W)"
export GRID_XTP_NATIVE_DIR="$W/xtp-native"
XLIB="$(REPO_ROOT="$REPO_ROOT" "$EMU/bin/grid-xtp-native")"
log "built $XLIB"
log "== 3. cREXX MI from the frozen cREXX source"
"$PKG/build.sh" "$W/out" "$(dirname "$XLIB")"
B="$W/out/build/bin"; M="$W/out/mods"
log "== 4. osslcrypto vectors"
( cd "$M" && "$B/rxc" -i "$B;." -o osslcrypto_test "$PKG/tests/osslcrypto_test.crexx" > "$W/rxc.log" 2>&1 && "$B/rxas" -o osslcrypto_test osslcrypto_test ) \
  || { cat "$W/rxc.log"; fail "osslcrypto_test did not compile"; }
"$B/rxbvm" "$M/osslcrypto_test" "$B/library" > "$W/ossl.out" 2>&1 || { cat "$W/ossl.out"; fail "osslcrypto_test exit $?"; }
cat "$W/ossl.out"
grep -q '^PASS: osslcrypto vectors' "$W/ossl.out" || fail "osslcrypto vectors"
log "== 5. QFXTP seal, cREXX against ooRexx"
export LD_LIBRARY_PATH="$XLIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX_PATH="$EMU/carrier/kit:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src" \
  "$REAL" "$PKG/tests/cross/seal_oorexx.rex" > "$W/seal_oorexx.out" 2>&1 || { cat "$W/seal_oorexx.out"; fail "seal_oorexx exit $?"; }
( cd "$M" && "$B/rxc" -i "$B;." -o seal_crexx "$PKG/tests/cross/seal_crexx.crexx" > "$W/rxc.log" 2>&1 && "$B/rxas" -o seal_crexx seal_crexx ) \
  || { cat "$W/rxc.log"; fail "seal_crexx did not compile"; }
"$B/rxbvm" "$M/seal_crexx" "$M/qfxtp" "$B/library" > "$W/seal_crexx.out" 2>&1 || { cat "$W/seal_crexx.out"; fail "seal_crexx exit $?"; }
cat "$W/seal_crexx.out"
[ -s "$W/seal_oorexx.out" ] || fail "the ooRexx seal printed nothing"
head -2 "$W/seal_crexx.out" > "$W/seal_crexx.2"
cmp -s "$W/seal_oorexx.out" "$W/seal_crexx.2" || { diff "$W/seal_oorexx.out" "$W/seal_crexx.2" || true; fail "cREXX seal differs from ooRexx"; }
grep -q '^open ok' "$W/seal_crexx.out" || fail "cREXX could not open its own seal"
log "seal identical; cREXX opens it"
export REXX_BIN="$PKG/tests/bin/rexx-or-crexx-mi" GRID_CREXX_MIS=MI4 CREXX_MI_RUNNER="$(cat "$W/out/runner.txt")"
scenario() {  # scenario NAME -- exit 0, GRID SCENARIO PASS, and every block committed once
  log "== $1: $(sed -n '1,2p' "$PKG/tests/scenarios/$1.scn" | tr -d '#' | tr '\n' ' ')"
  set +e; "$EMU/bin/grid-emulator" "$PKG/tests/scenarios/$1.scn" > "$W/$1.out" 2>&1; rc=$?; set -e
  grep -v 'QF XTP SESSION' "$W/$1.out" | grep -E 'J1|KILL|PROMOT|AUDIT|EXPECT|SCENARIO|FAIL|THREAD DIED' | grep -vE ' (ACK|BEAT|DELTA)\b' || true
  [ "$rc" -eq 0 ] || fail "$1 exit $rc"
  grep -q '^GRID SCENARIO PASS' "$W/$1.out" || fail "$1: no GRID SCENARIO PASS"
  grep -q 'J1.P1 steps 1-40 each committed once' "$W/$1.out" || fail "$1: blocks not each committed once"
  if grep -q 'THREAD DIED' "$W/$1.out"; then fail "$1: a grid thread died"; fi
  log "$1 PASS"
}
scenario standby_crexx
scenario standby_crexx_twice
log "PASS cREXX MI: osslcrypto vectors, seal identical, standby takeover both ways, every block committed once"
