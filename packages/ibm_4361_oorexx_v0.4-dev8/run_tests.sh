#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer. Code: Claude (Opus 5.6).
# ALCHEMY_REPO_ROOT names the repository; without it, the packages beside this one are used.
# HERCULES (program folder of the witness), TK5 (folder with the volumes) and CTCA_DEMO (that folder of TK5) add what needs them.
cd "$(dirname "$0")" || exit 2
P=${ALCHEMY_REPO_ROOT:+$ALCHEMY_REPO_ROOT/packages}; P=${P:-$PWD/..}
export REXX_PATH="$PWD/src:$PWD/isa:$P/msqlshim_v0.21.2/src:$P/oorexx_terminal_machine_v0.22-candidate23/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.3/src:$REXX_PATH"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
echo "1 everything compiles"; for f in src/*.cls tools/*.rex tests/*.rex tests/witness/*.rex; do rexxc "$f" -s || bad=1; done
echo "2 instructions: 690 cases against the answers of the witness, kept in tests/vectors"
rexx tests/witness/runcases.rex tests/vectors/cases.in "$W/ours" && rexx tests/witness/comparecases.rex tests/vectors/cases.in "$W/ours" tests/vectors/cases.witness 5 || bad=1
echo "3 configuration, cards, printer, panel, programmed symbols"; rexx tests/test_devices.rex || bad=1; rexx tests/test_lan.rex || bad=1
echo "3b stored operations against stepping, on random programs"; for s in 1 2 3; do rexx tests/test_operations.rex $s 40 || bad=1; done
if [ -n "$HERCULES" ]; then echo "4 the witness itself";  [ -c /dev/net/tun ] && { rexx tests/witness/lcs.rex | tail -1; }; sh tests/witness/all.sh 30 1 5 || bad=1; rexx tests/witness/privilege.rex || bad=1; else echo "4 skipped: HERCULES is not set"; fi
if [ -n "$CTCA_DEMO" ]; then echo "5 the 3270 graphics demo of TK5"; rexx tests/test_graphics.rex "$CTCA_DEMO" || bad=1; else echo "5 skipped: CTCA_DEMO is not set"; fi
if [ -n "$TK5" ]; then echo "6 frozen and thawed"; rexx tests/test_state.rex tools/tk5.conf "$TK5" || bad=1; else echo "6 skipped: TK5 is not set"; fi
if [ -n "$TK5" ] && [ -n "$TK5_STATE" ]; then echo "7 MVS by stored results and by stored operations against stepping"; rexx tests/test_jumps.rex tools/tk5.conf "$TK5" "$TK5_STATE" 1000000 500000 || bad=1; rexx tests/test_paths.rex tools/tk5.conf "$TK5" "$TK5_STATE" 1000000 1000000 || bad=1; else echo "7 skipped: TK5 and TK5_STATE are not set"; fi
[ $bad = 0 ] && echo "PASS" || echo "FAIL"; exit $bad
