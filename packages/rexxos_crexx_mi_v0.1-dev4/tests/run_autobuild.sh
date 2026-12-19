#!/usr/bin/env bash
# run_autobuild.sh -- qualification of the cREXX MI (rexxos_crexx_mi dev4) against the estate's own ooRexx code.
#   1. the package's files against SHA256SUMS;
#   2. XTP dev38's core, built by the grid emulator's own bin/grid-xtp-native, in this run's work folder;
#   3. build.sh: the cREXX MI on the cREXX develop binary snapshot (64af36ed10f0, ~/Downloads, SHA-256 checked), or
#      on the frozen cdeee3f source when CREXX_ARCHIVE names it;
#   4. osslcrypto against the RFC 4231, RFC 8439, FIPS 180-2 and RFC 8032 vectors;
#   5. the Queue Fabric XTP seal: cREXX byte-identical to the ooRexx QueueXTPCrypto seal of the same inputs; and the
#      dev2 calls (SHA-256, SHA-512, Ed25519 public key, sign, verify, secureequals) identical to oorexx_crypto's;
#   6. standby_crexx.scn: ooRexx live killed at step 5 of 40, the cREXX backup takes over, every block once;
#   7. standby_crexx_twice.scn: then the cREXX live killed at step 15, an ooRexx backup takes over, every block once.
# The scenarios run on the grid emulator named by GRID_EMULATOR (default rexxos_grid_emulator_v0.1-dev58), which starts
# MI4 through its runner hook (runner=crexx, GRID_MI_RUNNER_CREXX), under noshell.  Nothing is written in the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
EMU="$P/${GRID_EMULATOR:-rexxos_grid_emulator_v0.1-dev58}"
log() { echo "$(date -u +%H:%M:%S) CREXX-MI $*"; }
fail() { echo "$(date -u +%H:%M:%S) CREXX-MI FAIL $*"; exit 1; }
log "== 1. package files"
sha256sum -c --quiet SHA256SUMS && log "SHA256SUMS ok"
[ -d "$EMU" ] || fail "needs $EMU"
REAL="$(command -v rexx)" || fail "needs ooRexx (rexx on PATH)"
W="$(mktemp -d "${TMPDIR:-/tmp}/crexx_mi.XXXXXX")"
# dev4: the trap kills only this run's processes (REQ-00012937, the grid chat).  dev3 also ran pkill -f on
# "$EMU/bin/mi-process.rex", which matches every MI of that emulator version on the machine, so a grid suite running
# beside this test would lose its MIs.  As the grid emulator's run_tests.sh (dev56, emu.isolation): a process is this
# run's when GRID_WORK in its environment, or its command line, holds this run's W; every MI the emulator starts
# inherits GRID_WORK.
export GRID_WORK="$W"
mine() {      # mine PATTERN: the pids matching PATTERN that belong to this run
  local p
  for p in $(pgrep -f "$1" 2>/dev/null); do
    if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qF "GRID_WORK=$W" || tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -qF "$W"; then echo "$p"; fi
  done
}
trap 'for p in $(mine "$W/") $(mine "$EMU/bin/mi-process.rex"); do kill -9 "$p" 2>/dev/null || true; done; rm -rf "$W"' EXIT
log "== 2. XTP dev38 core (the grid emulator's bin/grid-xtp-native, in $W)"
export GRID_XTP_NATIVE_DIR="$W/xtp-native"
XLIB="$(REPO_ROOT="$REPO_ROOT" "$EMU/bin/grid-xtp-native")"
log "built $XLIB"
log "== 3. cREXX MI (${CREXX_ARCHIVE:+frozen source }${CREXX_ARCHIVE:-binary snapshot})"
"$PKG/build.sh" "$W/out" "$(dirname "$XLIB")"
B="$(cat "$W/out/crexx-bin.txt")"; M="$W/out/mods"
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
( cd "$M" && "$B/rxc" -i "$B;." -o crypto2_crexx "$PKG/tests/cross/crypto2_crexx.crexx" > "$W/rxc.log" 2>&1 && "$B/rxas" -o crypto2_crexx crypto2_crexx ) \
  || { cat "$W/rxc.log"; fail "crypto2_crexx did not compile"; }
"$B/rxbvm" "$M/crypto2_crexx" "$B/library" > "$W/crypto2_crexx.out" 2>&1 || { cat "$W/crypto2_crexx.out"; fail "crypto2_crexx exit $?"; }
REXX_PATH="$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src" \
  "$REAL" "$PKG/tests/cross/crypto2_oorexx.rex" > "$W/crypto2_oorexx.out" 2>&1 || { cat "$W/crypto2_oorexx.out"; fail "crypto2_oorexx exit $?"; }
cat "$W/crypto2_crexx.out"
cmp -s "$W/crypto2_oorexx.out" "$W/crypto2_crexx.out" || { diff "$W/crypto2_oorexx.out" "$W/crypto2_crexx.out" || true; fail "cREXX dev2 crypto differs from oorexx_crypto"; }
log "SHA-256, SHA-512, Ed25519 and secureequals identical to oorexx_crypto"
log "== 6. UTF-8 text on the wire (dev3): ooRexx to cREXX and back, and bytes that are not UTF-8 refused"
QFR="$EMU/carrier/kit:$P/oorexx_queue_fabric_v0.9-dev8/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src"
REXX_PATH="$QFR" "$REAL" "$PKG/tests/cross/utf8_oorexx.rex" encode "$W/utf8_in.qg" "$W/utf8_bad.qg" || fail "utf8_oorexx encode"
REXX_PATH="$QFR" "$REAL" "$PKG/tests/cross/utf8_oorexx.rex" expect > "$W/utf8_expect.out"
( cd "$M" && "$B/rxc" -i "$B;." -o utf8_crexx "$PKG/tests/cross/utf8_crexx.crexx" > "$W/rxc.log" 2>&1 && "$B/rxas" -o utf8_crexx utf8_crexx ) \
  || { cat "$W/rxc.log"; fail "utf8_crexx did not compile"; }
"$B/rxbvm" "$M/utf8_crexx" "$M/qgraph" "$B/library" -a "$W/utf8_in.qg" "$W/utf8_out.qg" "$W/utf8_bad.qg" > "$W/utf8_crexx.out" 2>&1 \
  || { cat "$W/utf8_crexx.out"; fail "utf8_crexx exit $?"; }
cat "$W/utf8_crexx.out"
grep -v '^bad refused' "$W/utf8_crexx.out" > "$W/utf8_crexx.lines"
cmp -s "$W/utf8_expect.out" "$W/utf8_crexx.lines" || { diff "$W/utf8_expect.out" "$W/utf8_crexx.lines" || true; fail "cREXX does not see ooRexx's text as ooRexx does"; }
grep -q '^bad refused' "$W/utf8_crexx.out" || fail "a graph holding bytes that are not UTF-8 was not refused"
REXX_PATH="$QFR" "$REAL" "$PKG/tests/cross/utf8_oorexx.rex" check "$W/utf8_out.qg" | tee "$W/utf8_check.out"
grep -q '^PASS' "$W/utf8_check.out" || fail "text from cREXX did not reach ooRexx as UTF-8"
log "UTF-8 text identical both ways; bytes that are not UTF-8 refused, the program goes on"
export GRID_MI_RUNNER_CREXX="$(cat "$W/out/runner.txt")"
log "MI4 runner (GRID_MI_RUNNER_CREXX): $GRID_MI_RUNNER_CREXX"
scenario() {  # scenario NAME -- exit 0, GRID SCENARIO PASS, and every block committed once
  log "== $1: $(sed -n '1,2p' "$PKG/tests/scenarios/$1.scn" | tr -d '#' | tr '\n' ' ')"
  set +e; "$EMU/bin/grid-emulator" "$PKG/tests/scenarios/$1.scn" > "$W/$1.out" 2>&1; rc=$?; set -e
  grep -v 'QF XTP SESSION' "$W/$1.out" | grep -E 'J1|KILL|PROMOT|AUDIT|EXPECT|SCENARIO|FAIL|THREAD DIED' | grep -vE ' (ACK|BEAT|DELTA)\b' || true
  [ "$rc" -eq 0 ] || fail "$1 exit $rc"
  grep -q '^GRID SCENARIO PASS' "$W/$1.out" || fail "$1: no GRID SCENARIO PASS"
  grep -q 'J1.P1 steps 1-40 each committed once' "$W/$1.out" || fail "$1: blocks not each committed once"
  if grep -q 'THREAD DIED' "$W/$1.out"; then fail "$1: a grid thread died"; fi
  # dev3: no quorum is judged before the first VIEW (dev2 logged this false line on start and on revive)
  if grep -q 'QUORUM LOST: sees 0 of 0' "$W/$1.out"; then fail "$1: a quorum was judged before the first VIEW"; fi
  # dev3: the full output stays in the run log, for the record
  echo "  ($1: $(wc -l < "$W/$1.out") lines of grid output; QUORUM lines: $(grep -c 'QUORUM' "$W/$1.out" || true))"
  log "$1 PASS"
}
scenario standby_crexx
scenario standby_crexx_twice
scenario standby_crexx_utf8
log "PASS cREXX MI: osslcrypto vectors, seal identical, standby takeover both ways, every block committed once"
