#!/usr/bin/env bash
# attach.sh -- a NewShell attached from outside (rexxos_grid_emulator v0.1-dev17; NSHRUN dev18).  Architecture: Tom Dyer.
# Coding: Claude (Opus 5.5), grid chat.  Runs examples/attach.scn with throwaway keys (made here, in this run's own
# directory, removed on exit) and drives it with bin/gridsh.rex:
#  1. a wrong key is refused (ERR AUTH, exit 1)
#  2. USER: WHOAMI, DISCOVER (SVC.DOCS), CALL and WAIT, and a fault refused (SYSOP only)
#  3. SYSOP: an append in flight, the live's site bulldozed at once; a NEW session asks again by the same request id;
#     then a read: "hello" + newline + "world" is 11 bytes, so the append happened exactly once (twice would be 17)
#  2b. dev18: NewShell in an MI from outside: NSHRUN as USER reads; a write is refused for USER and done for SYSOP
#  2c. dev19: a NewShell plan (NSHPLANS) driven from outside; its live MI killed between steps; the plan finishes
#  4. EVENTS: the log read from outside, then only what is newer
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/grid_attach.XXXXXX")"
trap 'kill "$pid" 2>/dev/null || true; rm -rf "$W"' EXIT
REXX="${REXX_BIN:-rexx}"
hex() { od -An -tx1 -N32 /dev/urandom | tr -d ' \n'; }
printf 'USER %s\nSYSOP %s\n' "$(hex)" "$(hex)" > "$W/keys"; chmod 600 "$W/keys"
printf 'USER %s\n' "$(hex)" > "$W/wrong"
export GRID_CONTROL_KEYS="$W/keys" GRID_EVENTS="$W/events.log"
"$PKG/bin/grid-emulator" "$PKG/examples/attach.scn" --quiet > "$W/run.txt" 2>&1 &
pid=$!
for i in $(seq 1 300); do grep -q 'SERVING DOCS.P1' "$W/events.log" 2>/dev/null && break; sleep 0.1; done
grep -q 'SERVING DOCS.P1' "$W/events.log" || { cat "$W/run.txt"; echo "FAIL the service never came up"; exit 1; }
gs() { "$PKG/bin/gridsh" 7751 "$1" "$2"; }
need() { grep -qF -- "$2" "$1" || { cat "$1"; echo "FAIL missing: $2"; exit 1; }; }
echo "-- 1. a wrong key"
set +e; echo "WHOAMI" | gs "$W/wrong" USER > "$W/a1.txt" 2>&1; rc=$?; set -e
cat "$W/a1.txt"; [ "$rc" = "1" ] || { echo "FAIL a wrong key was not refused (exit $rc)"; exit 1; }; need "$W/a1.txt" "ERR AUTH"
echo "-- 2. USER"
printf 'WHOAMI\nDISCOVER\nCALL DOCS att1 put note1 hello\nWAIT att1 20\nKILL MI1\n' | gs "$W/keys" USER > "$W/a2.txt" 2>&1
cat "$W/a2.txt"
need "$W/a2.txt" "USER at MU-GLA"; need "$W/a2.txt" "SVC.DOCS holder="; need "$W/a2.txt" "REPLY att1"
need "$W/a2.txt" "put note1 5"; need "$W/a2.txt" "ERR role USER may not KILL"
echo "-- 2b. NewShell in MI2 from outside (dev18)"
printf "NSHRUN MI2 n1 return mi~name mi~zone mi~profile\nWAIT n1 20\nNSHRUN MI2 n2 f = fs~create('shared/u.txt'); return f~relPath\nWAIT n2 20\n" | gs "$W/keys" USER > "$W/n1.txt" 2>&1
printf "NSHRUN MI2 n3 f = fs~create('shared/u.txt'); return f~relPath\nWAIT n3 20\nNSHRUN MI2 n4 return mi~services\nWAIT n4 20\n" | gs "$W/keys" SYSOP > "$W/n2.txt" 2>&1
cat "$W/n1.txt" "$W/n2.txt"
need "$W/n1.txt" "SENT n1 to MI2 as user"; need "$W/n1.txt" "MI2 UK MI"; need "$W/n1.txt" "REFUSED"; need "$W/n1.txt" "user may not FILESYSTEM~create"
need "$W/n2.txt" "SENT n3 to MI2 as sysop"; need "$W/n2.txt" "shared/u.txt"; need "$W/n2.txt" "REPLY n4"
echo "-- 2c. a NewShell plan driven from outside; its live MI killed between steps (dev19)"
grep -q 'SERVING NSHPLANS.P1' "$W/events.log" || sleep 5
printf "DISCOVER\nCALL NSHPLANS p1 define cut SAFE: store~write('x', 'one'); return 'one' ;; ONCE: notify~tell('ops', 'cut' store~read('x')); return 'told'\nWAIT p1 20\nCALL NSHPLANS p2 step cut 1\nWAIT p2 20\n" | gs "$W/keys" SYSOP > "$W/p1.txt" 2>&1
plive=$(grep -o 'SVC.NSHPLANS holder=[A-Z0-9]*' "$W/p1.txt" | head -1 | cut -d= -f2)
printf "KILL %s\nCALL NSHPLANS p3 step cut 2\nWAIT p3 40\nCALL NSHPLANS p2 step cut 1\nWAIT p2 20\nCALL NSHPLANS p4 status cut\nWAIT p4 20\n" "$plive" | gs "$W/keys" SYSOP > "$W/p2.txt" 2>&1
cat "$W/p1.txt" "$W/p2.txt"
need "$W/p1.txt" "defined cut 2 steps"; need "$W/p1.txt" "step cut 1 SAFE RAN: one"
need "$W/p2.txt" "OK KILL $plive"; need "$W/p2.txt" "step cut 2 ONCE RAN: told"; need "$W/p2.txt" "plan cut 2/2"
grep "REPLY p3" "$W/p2.txt" | grep -q "from $plive " && { echo "FAIL step 2 answered by the killed MI $plive"; exit 1; }
live=$(grep -o 'SVC.DOCS holder=[A-Z0-9]*' "$W/a2.txt" | head -1 | cut -d= -f2)
site=$(grep -h "ALIVE at" "$W/events.log" | grep " $live " | head -1 | sed 's/.*ALIVE at \([a-z-]*\).*/\1/')
echo "-- 3. SYSOP: append in flight, the live's site ($live, $site) bulldozed, a new session asks again"
printf 'CALL DOCS att2 append note1 world\nKILL SITE %s 8\nRECONNECT\nCALL DOCS att2 append note1 world\nWAIT att2 40\nCALL DOCS att3 get note1\nWAIT att3 30\nRESULT att2\n' "$site" | gs "$W/keys" SYSOP > "$W/a3.txt" 2>&1
cat "$W/a3.txt"
need "$W/a3.txt" "OK KILL SITE $site"; need "$W/a3.txt" "REPLY att2"; need "$W/a3.txt" "append note1 11"
need "$W/a3.txt" "REPLY att3"; need "$W/a3.txt" "get note1 11 "
echo "-- 4. EVENTS"
printf 'EVENTS 0\n' | gs "$W/keys" USER > "$W/a4.txt" 2>&1
n=$(grep -o '^NEXT [0-9]*' "$W/a4.txt" | tail -1 | cut -d' ' -f2)
printf 'EVENTS %s\n' "$n" | gs "$W/keys" USER > "$W/a5.txt" 2>&1
need "$W/a4.txt" "EVENT 1 "; echo "events: $(grep -c '^EVENT ' "$W/a4.txt") read, then $(grep -c '^EVENT ' "$W/a5.txt") newer after $n"
grep -q "^EVENT $n " "$W/a5.txt" && { echo "FAIL EVENTS $n repeated line $n"; exit 1; }
wait "$pid"; rc=$?
tail -8 "$W/run.txt"
[ "$rc" = "0" ] && grep -q '^GRID SCENARIO PASS$' "$W/run.txt" || { echo "FAIL attach.scn (exit $rc)"; exit 1; }
grep -h 'RECOVERED\|DUPLICATE DOCS\|PROMOTED' "$W/events.log" | cut -c1-150
echo "PASS attach"
