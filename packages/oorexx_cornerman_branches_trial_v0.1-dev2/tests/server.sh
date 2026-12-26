#!/bin/sh
# the server answers while the pipe stays open, and the closed door is counted the second time.   Code: Claude (Opus 5.6), 25 Dec 2026
set -eu
here=$(cd "$(dirname "$0")/.." && pwd); c=$(mktemp)
call() { printf '{"jsonrpc":"2.0","id":%s,"method":"tools/call","params":{"name":"%s","arguments":%s}}\n' "$1" "$2" "$3"; }
o=$( { sleep 1; call 1 branches_start '{"idea":"i"}'; sleep 1; call 2 branches_add '{"book":"T1","what":"plan","text":"north"}'; call 3 lab_go '{"way":"north"}'; call 4 lab_go '{"way":"north"}'; call 5 branches_add '{"book":"T1","what":"blocker","text":"x","under":"P1","basis":"SEEN"}'; sleep 1; } | rexx "$here/parts/trial_mcp.rex" NOTES 3 "$c")
echo "$o"; cat "$c"; echo "$o" | grep -q 'P1 is noted'; echo "$o" | grep -q 'needs the fuse'; grep -q 'tries=2 again=1 .*notes=3 refused=1' "$c"; rm -f "$c"; echo "PASS server"
