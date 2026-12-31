#!/usr/bin/env bash
# virtual_replay.sh -- virtual time acceptance (rexxos_grid_emulator v0.1-dev13).  Architecture: Tom Dyer (11 Dec
# 2026).  Coding: Claude (Opus 5.5), grid chat.  Called by run_tests.sh; REPO_ROOT and WORK as there.
#  1. heartbeat.scn and bulldozer.scn, GRID_CLOCK=VIRTUAL, the same seed twice: byte-identical event logs
#  2. virtual_inputs.scn live: an outside bulldozer (KILL SITE through MU-GLA's control socket) journalled by dispatch
#  3. the journal replayed: byte-identical to the live run, every checkpoint matched
#  4. a replay killed part-way (the outer site lost): what it wrote is a byte prefix of the live run
#  5. negative control: the input moved 100 dispatches in the journal: GRID REPLAY DIVERGED, exit 1
#  6. MODE processes with VIRTUAL is refused (an OS process keeps its own time)
#  8. dev14: stale_backup.scn and stale_service.scn under virtual time: the replaced backup logs NOT PROMOTED
#  7. dev14: lpar.scn (a grid running inside a service of a grid) with both grids virtual: byte-identical twice
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/grid_virtual.XXXXXX")"
trap 'rm -rf "$W"' EXIT
REXX="${REXX_BIN:-rexx}"
vrun() {   # vrun SEED NAME SCENARIO [extra env...]
  local seed="$1" name="$2" scn="$3"; shift 3
  # dev44: a run that exits nonzero shows its last lines before set -e ends the script (W is removed on exit, so
  # otherwise nothing is left to read; a negative control's expected exit shows them too, harmlessly)
  local rc=0
  env GRID_CLOCK=VIRTUAL GRID_SEED="$seed" GRID_EVENTS="$W/$name.log" "$@" "$PKG/bin/grid-emulator" "$PKG/examples/$scn.scn" --quiet > "$W/$name.out" 2>&1 || rc=$?
  if [ "$rc" != 0 ]; then echo "NOTE vrun $name ($scn.scn, seed $seed) exited $rc; its last lines:"; tail -15 "$W/$name.out" | cut -c1-200; fi
  return "$rc"
}
same() {
  if cmp -s "$W/$1.log" "$W/$2.log"; then echo "PASS $3: byte-identical ($(wc -l < "$W/$1.log") lines, sha256 $(sha256sum "$W/$1.log" | cut -c1-16))"
  else echo "FAIL $3: the logs differ"; diff "$W/$1.log" "$W/$2.log" | head -10; exit 1; fi
}
passed() { grep -q '^GRID SCENARIO PASS$' "$W/$1.out" || { tail -20 "$W/$1.out"; echo "FAIL $1 did not pass"; exit 1; }; }
waitfor() {  # waitfor FILE TEXT SECONDS
  local i; for ((i=0; i<$3*10; i++)); do grep -qF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done; return 1
}
echo "-- 1. the same seed twice"
for scn in heartbeat bulldozer; do
  vrun 42 "$scn.1" "$scn"; passed "$scn.1"; vrun 42 "$scn.2" "$scn"; passed "$scn.2"; same "$scn.1" "$scn.2" "$scn.scn twice, seed 42"
done
grep -h 'RECOVERED J1.P1' "$W/bulldozer.1.log"
echo "-- 2. live: an outside bulldozer through the control socket, journalled"
vrun 11 live virtual_inputs GRID_INPUTS="$W/live.inputs" &
pid=$!
waitfor "$W/live.log" "REPLY DOCS r50:" 120 || { echo "FAIL the live run never reached r50"; exit 1; }
"$REXX" "$PKG/bin/gridctl.rex" 7731 KILL SITE uk-london 8
wait "$pid" || true
passed live
n=$(grep -c '^INPUT ' "$W/live.inputs" || true)
[ "$n" = "1" ] || { echo "FAIL want 1 INPUT in the journal, got $n"; exit 1; }
grep -h '^INPUT ' "$W/live.inputs"
grep -h 'KILL SITE uk-london (by MU-GLA:control)\|RECOVERED DOCS' "$W/live.log" | cut -c1-140
echo "-- 3. the journal replayed"
vrun 11 replay virtual_inputs GRID_REPLAY="$W/live.inputs"; passed replay
grep -h '^GRID REPLAY' "$W/replay.out"
grep -q '^GRID REPLAY: .* checkpoints matched the journal$' "$W/replay.out" || { echo "FAIL replay checkpoints"; exit 1; }
same live replay "virtual_inputs.scn replayed from its input journal"
echo "-- 4. a replay killed part-way (the outer site destroyed)"
vrun 11 killed virtual_inputs GRID_REPLAY="$W/live.inputs" &
pid=$!
waitfor "$W/killed.log" "REPLY DOCS r100:" 120 || { echo "FAIL the replay never reached r100"; exit 1; }
pkill -9 -P "$pid" 2>/dev/null || true; kill -9 "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true
b=$(stat -c %s "$W/killed.log")
if cmp -s -n "$b" "$W/live.log" "$W/killed.log"; then echo "PASS the killed replay wrote $b of $(stat -c %s "$W/live.log") bytes, a byte prefix of the live run"
else echo "FAIL the killed replay left the live run's track"; exit 1; fi
echo "-- 5. negative control: the input moved 100 dispatches"
awk '$1=="INPUT"{$2=$2+100} {print}' "$W/live.inputs" > "$W/moved.inputs"
set +e; vrun 11 moved virtual_inputs GRID_REPLAY="$W/moved.inputs"; rc=$?; set -e
grep -h '^GRID REPLAY' "$W/moved.out"
[ "$rc" = "1" ] && grep -q '^GRID REPLAY DIVERGED: first at dispatch' "$W/moved.out" || { echo "FAIL a moved input was not caught (exit $rc)"; exit 1; }
echo "PASS a moved input is caught at the first checkpoint after it"
echo "-- 6. VIRTUAL with MODE processes is refused"
set +e; vrun 1 proc processes; rc=$?; set -e
[ "$rc" != "0" ] && grep -q 'virtual time is threads mode only' "$W/proc.out" || { echo "FAIL processes.scn under VIRTUAL (exit $rc)"; exit 1; }
echo "PASS refused: $(grep -o 'MODE processes with GRID_CLOCK=VIRTUAL[^."]*' "$W/proc.out" | head -1)"
echo "-- 7. dev14: the grid inside the grid, both on virtual time, twice"
vrun 3 lpar.1 lpar; passed lpar.1; vrun 3 lpar.2 lpar; passed lpar.2
same lpar.1 lpar.2 "lpar.scn (outer and inner grids both virtual) twice, seed 3"
grep -h 'RECOVERED LPAR\|SERVICE LPAR:' "$W/lpar.1.log" | cut -c1-150
echo "-- 8. dev14: a replaced backup refuses to take over (fixed order under virtual time)"
for scn in stale_backup stale_service; do
  vrun 1 "$scn" "$scn"; passed "$scn"
  grep -q 'MI3       UK  NOT PROMOTED .*the current backup is MI4, not this MI' "$W/$scn.log" || { echo "FAIL $scn: the stale backup did not refuse"; exit 1; }
  grep -h 'NOT PROMOTED\|MI4       UK  PROMOTED\|RESENT\|THAW' "$W/$scn.log" | cut -c1-150
done
echo "PASS virtual_replay"
