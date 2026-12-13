#!/usr/bin/env bash
# unit_xtpqf.sh -- two OS processes ("tasks") carry Queue Fabric to each other over XTP sessions on UDP, both ways at
# once, with no TCP: Queue Fabric's QueueXTPClientTransport sends, QueueXtpListener receives, one route file.
# Then a stranger with the wrong key is refused.  rexxos_grid_emulator v0.1-dev22.
# Architecture: Tom Dyer (13 Dec 2026: "ensure that queue fabric can be carried between tasks on the emulator ... xtp
# over udp").  Coding: Claude (Opus 5.5).  Needs REXX_PATH and LD_LIBRARY_PATH as run_tests.sh sets them.
set -uo pipefail
PKG=/home/claude/work/emurepo/packages/rexxos_grid_emulator_v0.1-dev22
R="$(mktemp -d "${TMPDIR:-/tmp}/grid-emu.xtpqf.XXXXXX")"; trap 'pkill -9 -f "$R" 2>/dev/null; rm -rf "$R"' EXIT
REXX="${REXX_BIN:-rexx}"
K=$("$REXX" -e 'say .CryptoHash~hashString("unit_xtpqf"date("S")time("L")random(), "SHA256")~lower' 2>/dev/null) || K=""
[ ${#K} -eq 64 ] || K=$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')
timeout -s KILL 120 "$REXX" "/home/claude/work/svcprobe/svc_task.rex" A B 40 "$K" "$R" > "$R/a.out" 2>&1 & A=$!
timeout -s KILL 120 "$REXX" "/home/claude/work/svcprobe/svc_task.rex" B A 40 "$K" "$R" > "$R/b.out" 2>&1; rb=$?
wait $A; ra=$?
cat "$R/a.out" "$R/b.out" | grep -E "listening|RESULT|FAIL|pump" | head -12
[ $ra -eq 0 ] && [ $rb -eq 0 ] && grep -q "^RESULT A sent 40 of 40 .* received 40 of 40; in order 1" "$R/a.out" && grep -q "^RESULT B sent 40 of 40 .* received 40 of 40; in order 1" "$R/b.out" \
  && grep -q "udp	127.0.0.1:" "$R/routes.tsv" || { echo "FAIL svc_probe: two tasks, both ways at once (a=$ra b=$rb)"; cat "$R/a.out" "$R/b.out" | tail -20; exit 1; }
echo "PASS svc_probe: two tasks, Queue Fabric both ways at once over XTP sessions on UDP, 40 each, in order"
# a sender with another key: the listener refuses it and puts nothing in the queue
rm -f "$R"/*.port
timeout -s KILL 60 "$REXX" "/home/claude/work/svcprobe/svc_task.rex" C D 3 "$K" "$R" > "$R/c.out" 2>&1 & C=$!
K2=$(echo "$K" | rev)
timeout -s KILL 60 "$REXX" "/home/claude/work/svcprobe/svc_task.rex" D C 3 "$K2" "$R" > "$R/d.out" 2>&1; wait $C
grep -q "received 0 of 3" "$R/c.out" && grep -q "pump" "$R/d.out" || { echo "FAIL svc_probe: a wrong key was not refused"; tail -5 "$R/c.out" "$R/d.out"; exit 1; }
echo "PASS svc_probe: a sender with the wrong key is refused; nothing reaches the queue"
