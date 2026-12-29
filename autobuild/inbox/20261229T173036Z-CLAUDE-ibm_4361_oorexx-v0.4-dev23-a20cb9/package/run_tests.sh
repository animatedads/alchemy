#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer. Code: Claude (Opus 5.6).
# ALCHEMY_REPO_ROOT names the repository; without it, the packages beside this one are used.
# HERCULES (program folder of the witness), TK5 (folder with the volumes) and CTCA_DEMO (that folder of TK5) add what needs them.
cd "$(dirname "$0")" || exit 2
P=${ALCHEMY_REPO_ROOT:+$ALCHEMY_REPO_ROOT/packages}; P=${P:-$PWD/..}
export REXX_PATH="$PWD/src:$PWD/isa:$P/msqlshim_v0.21.2/src:$P/oorexx_terminal_machine_v0.22-candidate23/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.3/src:$REXX_PATH"
export S370_BLOCKS=0                                      # the tests step; section 9 is the block engine
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
echo "1 everything compiles"; for f in src/*.cls tests/*.cls tools/*.rex tests/*.rex tests/witness/*.rex; do case $f in */S370Block.cls) ;; */S370Timeline.cls|*/timeline.rex|*/test_timeline.rex) rexxc "$f" -s >/dev/null 2>&1 || [ -z "$REXXSQL" ] || bad=1;; *) rexxc "$f" -s || bad=1;; esac; done
echo "1b nothing is added to nothing"; rexx tests/check_plus_zero.rex src/*.cls tools/*.rex tests/*.rex tests/witness/*.rex guest/*.rex || bad=1
echo "2 instructions: 690 cases against the answers of the witness, kept in tests/vectors"
rexx tests/witness/runcases.rex tests/vectors/cases.in "$W/ours" && rexx tests/witness/comparecases.rex tests/vectors/cases.in "$W/ours" tests/vectors/cases.witness 5 || bad=1
echo "3 configuration, cards, printer, panel, programmed symbols"; rexx tests/test_devices.rex || bad=1; rexx tests/test_lan.rex || bad=1; rexx tests/test_gateway.rex || bad=1; rexx tests/test_offload.rex || bad=1; rexx tests/test_x75.rex || bad=1; rexx tests/test_links.rex || bad=1; rexx tests/test_changes.rex || bad=1
echo "3a the notice about the block engine"; rexx tests/test_notice.rex 0 || bad=1; REXX_PATH="$REXX_PATH:$P/oorexx_logging_v0.7/src" rexx tests/test_notice.rex 0 || bad=1
echo "3c several machines as one: clock, coupling facility, shared disk, fencing"; rexx tests/test_sysplex.rex 0 >"$W/plex" || bad=1; grep -v "^  ok" "$W/plex"
echo "3b stored operations against stepping, on random programs"; for s in 1 2 3; do rexx tests/test_operations.rex $s 40 || bad=1; done
if [ -n "$HERCULES" ]; then echo "4 the witness itself";  [ -c /dev/net/tun ] && { rexx tests/witness/lcs.rex | tail -1; }; sh tests/witness/all.sh 30 1 5 || bad=1; rexx tests/witness/privilege.rex || bad=1; else echo "4 skipped: HERCULES is not set"; fi
if [ -n "$CTCA_DEMO" ]; then echo "5 the 3270 graphics demo of TK5"; rexx tests/test_graphics.rex "$CTCA_DEMO" || bad=1; else echo "5 skipped: CTCA_DEMO is not set"; fi
if [ -n "$TK5" ]; then echo "6 frozen and thawed"; rexx tests/test_state.rex tools/tk5.conf "$TK5" || bad=1; else echo "6 skipped: TK5 is not set"; fi
if [ -n "$TK5" ] && [ -n "$TK5_STATE" ]; then echo "7 MVS by stored results and by stored operations against stepping"; rexx tests/test_jumps.rex tools/tk5.conf "$TK5" "$TK5_STATE" 1000000 500000 || bad=1; rexx tests/test_paths.rex tools/tk5.conf "$TK5" "$TK5_STATE" 1000000 1000000 || bad=1; else echo "7 skipped: TK5 and TK5_STATE are not set"; fi
if [ -n "$TK5" ] && [ -n "$TK5_STATE" ] && [ -n "$REXXSQL" ]; then echo "8 a timeline in SQLite: learned, then jumped"; export LD_LIBRARY_PATH="$REXXSQL:$LD_LIBRARY_PATH" REXX_PATH="$REXX_PATH:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends_v0.3.2/src"; rexx tests/test_timeline.rex tools/tk5.conf "$TK5" "$TK5_STATE" 1000000 || bad=1; else echo "8 skipped: TK5, TK5_STATE and REXXSQL (folder of librexxsql.so) are not all set"; fi
if command -v g++ >/dev/null && sh native/build.sh "$W/native"; then echo "9 the block engine: the same 690 cases, 160 random ones, and MVS, against stepping"; export LD_LIBRARY_PATH="$W/native:$LD_LIBRARY_PATH"
  S370_BLOCKS=1 rexx tests/witness/runcases.rex tests/vectors/cases.in "$W/blocks" && cmp "$W/ours" "$W/blocks" && echo "PASS the same storage, bit for bit" || bad=1
  for s in 21 22 23 24; do rexx tests/witness/makecases.rex "$W/in" 40 $s >/dev/null && rexx tests/witness/runcases.rex "$W/in" "$W/a" >/dev/null && S370_BLOCKS=1 rexx tests/witness/runcases.rex "$W/in" "$W/b" >/dev/null && cmp "$W/a" "$W/b" || { echo "FAIL seed $s"; bad=1; }; done
  rexx tests/test_block_edges.rex 1500 7 || bad=1
  rexx tests/test_table_end.rex || bad=1
  rexx tests/test_sysplex.rex 1 >"$W/plex" || bad=1; grep -v "^  ok" "$W/plex"
  rexx tests/test_stare.rex || bad=1
  rexx tests/test_notice.rex 1 || bad=1
  F="20 21 22 23 24 25 26 27 29 2A 2B 2C 2D 2E 2F 30 31 32 33 34 35 36 37 39 3A 3B 3C 3D 3E 3F 67 69 6A 6B 6C 6D 6E 6F 79 7A 7B 7C 7D 7E 7F"
  for s in 61 62; do rexx tests/witness/makecases.rex "$W/in" 60 $s $F >/dev/null && rexx tests/witness/runcases.rex "$W/in" "$W/a" >/dev/null && S370_BLOCKS=1 rexx tests/witness/runcases.rex "$W/in" "$W/b" >/dev/null && cmp "$W/a" "$W/b" && echo "PASS 2700 floating point cases, the same bit for bit, seed $s" || { echo "FAIL floating point seed $s"; bad=1; }; done
  [ -n "$TK5" ] && [ -n "$TK5_STATE" ] || echo "NOT TESTED: MVS in blocks against stepping, TK5 or TK5_STATE is not set"
  [ -n "$TK5" ] && [ -n "$TK5_STATE" ] && { rexx tests/test_block.rex tools/tk5.conf "$TK5" "$TK5_STATE" 3000000 || bad=1; }
else echo "9 skipped: no g++, or no ooRexx headers"; fi
[ $bad = 0 ] && echo "PASS" || echo "FAIL"; exit $bad
