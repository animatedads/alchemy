#!/bin/sh
# run_tests.sh - Ringside: the rules, a web product, a changed web product, a system in a cage, a runbook that is out of date.  Claude (Opus 5.6)
RS=$(cd "$(dirname "$0")" && pwd); export RS; cd "$RS" || exit 2; : "${ALCHEMY_REPO_ROOT:=$(cd "$RS/../.." && pwd)}"; export ALCHEMY_REPO_ROOT; P=$ALCHEMY_REPO_ROOT/packages
T=$(mktemp -d); BAD=0; S1=; S2=; S3=; trap 'kill $S1 $S2 $S3 2>/dev/null; rm -rf "$T"' EXIT; BASE=${REXX_PATH:-}
ok() { if [ "$2" = 0 ]; then echo "   ok    $1"; else echo "   FAILED $1"; BAD=1; fi; }
has() { grep -q -- "$2" "$3"; ok "$1" $?; }
hasnt() { ! grep -q -- "$2" "$3"; ok "$1" $?; }
need() { [ -e "$1" ] || { echo "missing $1"; exit 2; }; }
web() { ( WEB_HOME=$P/oorexx_browser_v0.1-dev24; export WEB_HOME; REXX_PATH=$RS/src:$BASE; . "$WEB_HOME/env.sh"; rexx "$@" ); }
cage() { ( CAGE_HOME=$P/oorexx_steel_cage_v0.1-dev4; CAGE_FIRST=$RS/src; export CAGE_HOME CAGE_FIRST; . "$CAGE_HOME/bin/env.sh" || exit 2; LD_LIBRARY_PATH=$P/oorexx_foreign_runtime_v0.22.6/build:$LD_LIBRARY_PATH; export LD_LIBRARY_PATH; rexx "$@" ); }
need "$P/oorexx_browser_v0.1-dev24/env.sh"; need "$P/oorexx_steel_cage_v0.1-dev4/bin/env.sh"
port() { python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }

echo "1 the rules of the writer"; mkdir "$T/r"; REXX_PATH=$RS/src:$BASE rexx tests/rules.rex "$T/r" > "$T/rules" 2>&1; cat "$T/rules"; has "22 of 22" '^22 of 22 passed' "$T/rules"

echo "2 a web product"; A=$(port); python3 tests/library.py $A & S1=$!; B=$(port); python3 tests/library.py $B "Save book" & S2=$!; sleep 1
sed "s/PORT/$A/g" books/library.target > "$T/lib.target"; web bin/write.rex "$T/lib.target" "$T/lib" tests/library.said > "$T/o" 2>&1; grep 'REFUSED\|proven\|FAILED\|rror' "$T/o"
[ "$(grep -c REFUSED "$T/o")" = 4 ]; ok "four things that are not so are refused, and no others" $?
has "D5 3 of 3 proven" '^ *3 of 3 proven' "$T/o"
web bin/print.rex "$T/lib.target" "$T/lib" HTML > "$T/lib.html"; web bin/print.rex "$T/lib.target" "$T/lib" MD > "$T/lib.md"; python3 tests/words.py "$T/lib" "$T/lib.html" "$T/lib.md"; ok "the pages have each value letter for letter" $?
hasnt "invented words are in no page" 'successfully' "$T/lib.md"
if [ -n "${RS_PYTHON:-}" ]; then "$RS_PYTHON" tools/chrome.py "$T/lib" http://127.0.0.1:$A "$T/pics" -- python3 -c "import urllib.request as u; u.build_opener(u.ProxyHandler({})).open('http://127.0.0.1:$A/empty', b'')"; ok "Chrome does the manual" $?; 
  C=$(port); python3 tests/library.py $C "Put on the shelf" inline & S3=$!; sleep 1; sed "s/PORT/$C/g" books/library.target > "$T/in.target"; web bin/write.rex "$T/in.target" "$T/in" tests/library.said > "$T/o" 2>&1
  "$RS_PYTHON" tools/chrome.py "$T/in" http://127.0.0.1:$C "$T/pics2" -- python3 -c "import urllib.request as u; u.build_opener(u.ProxyHandler({})).open('http://127.0.0.1:$C/empty', b'')" > "$T/o"; cat "$T/o"
  if grep -q 'CHROME 3 of 3' "$T/o"; then echo "   ok    the browsers agree on onsubmit= as well"; else web bin/print.rex "$T/in.target" "$T/in" MD > "$T/in.md"; hasnt "where the two browsers differ the task is not printed" '^## Take a book away' "$T/in.md"; has "and the others are" '^## Lend a book' "$T/in.md"; fi
else echo "   NOT TESTED in Chrome: RS_PYTHON is not set"; fi

echo "3 a new version of the web product"; sed "s/PORT/$B/g" books/library.target > "$T/new.target"; cp "$T/lib" "$T/new"; web bin/write.rex "$T/new.target" "$T/new" CHECK > "$T/o" 2>&1; cat "$T/o"
has "D6 task and step are named" 'step 4 of "Put a book on the shelf"' "$T/o"; web bin/print.rex "$T/new.target" "$T/new" MD > "$T/new.md"; hasnt "D5 what fails is not printed" '^## Put a book' "$T/new.md"

echo "4 a system in a cage"; mkdir "$T/sec"; echo SESAME > "$T/sec/clerk"; sed "s#MODELS#$P/oorexx_steel_cage_v0.1-dev4/models#; s#SECRETS#$T/sec#" books/pair.target > "$T/pair.target"
cage bin/write.rex "$T/pair.target" "$T/pair" tests/pair.said > "$T/o" 2>&1; grep 'REFUSED\|proven\|FAILED\|rror' "$T/o"; has "D13 D15 4 of 4 proven" '^ *4 of 4 proven' "$T/o"
web bin/print.rex "$T/pair.target" "$T/pair" HTML > "$T/pair.html"; web bin/print.rex "$T/pair.target" "$T/pair" MD > "$T/pair.md"; python3 tests/words.py "$T/pair" "$T/pair.html" "$T/pair.md"; ok "each command letter for letter" $?
has "D14 the day of the rehearsal" "Last rehearsed: $(date +%Y-%m-%d)" "$T/pair.md"; ! grep -q SESAME "$T/pair" "$T/pair.journal" "$T/pair.html" "$T/pair.md"; ok "D8 the password is in no file" $?

echo "5 a runbook with one step missing"; python3 - "$T/pair" "$T/gone" <<'P'
import json, sys
b = json.load(open(sys.argv[1])); t = next(t for t in b['topics'] if t['kind'] == 'runbook'); n = len(t['steps']); t['steps'] = [s for s in t['steps'] if not s['value'].startswith('VRYCFG')]; assert len(t['steps']) == n - 1; json.dump(b, open(sys.argv[2], 'w'))
P
ok "one step is taken out" $?; cage bin/write.rex "$T/pair.target" "$T/gone" CHECK > "$T/o" 2>&1; cat "$T/o"; has "D14 the rehearsal fails at a named step" 'FAILED.*of "NODEA is lost"' "$T/o"
web bin/print.rex "$T/pair.target" "$T/gone" MD > "$T/gone.md"; hasnt "and that plan is not printed" '^## NODEA is lost' "$T/gone.md"; has "but the reader is told" 'left out' "$T/gone.md"
[ $BAD = 0 ] && echo "ALL PASS"; exit $BAD
