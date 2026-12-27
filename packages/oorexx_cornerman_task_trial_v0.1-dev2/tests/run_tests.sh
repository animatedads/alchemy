#!/usr/bin/env bash
# sh tests/run_tests.sh   with ALCHEMY_REPO_ROOT set. No model is asked and nothing leaves the computer.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026.
K="$(cd "$(dirname "$0")/.." && pwd)"; T="$(mktemp -d /tmp/trialtest-XXXXXX)"; S=""; bad=0; n=0
trap '[ -n "$S" ] && kill $S 2>/dev/null; case "$T" in /tmp/trialtest-??????) rm -rf "$T";; esac' EXIT
is() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$3] and came [$2]"; bad=$((bad+1)); fi; }
has() { n=$((n+1)); if grep -qF -- "$2" "$3"; then echo "ok   $1"; else echo "FAIL $1: [$2] is not there"; bad=$((bad+1)); fi; }
hasnt() { n=$((n+1)); if grep -rqF -- "$2" "$3"; then echo "FAIL $1: [$2] is there"; bad=$((bad+1)); else echo "ok   $1"; fi; }
mkdir -p "$T/home/Downloads" "$T/bin"
HAVE=1; command -v claude >/dev/null || { HAVE=0; printf '#!/bin/sh\nexit 1\n' > "$T/bin/claude"; chmod +x "$T/bin/claude"; export PATH="$PATH:$T/bin"; }
before="$(ls -d /tmp/cornerman-task-?????? 2>/dev/null)"
bash "$K/run-task-trial.sh" claude-haiku-5-5 --check-held-back > "$T/held" 2>&1
is "TR08 a sound program with a map" "$(grep '^reference_map' "$T/held")" "reference_map.cpp: 10 of 10 held-back tests passed"
is "TR08 a sound program with a vector" "$(grep '^reference_vector' "$T/held")" "reference_vector.cpp: 10 of 10 held-back tests passed"
for x in count order sign; do is "TR08 wrong_$x is caught by one test" "$(grep "^wrong_$x" "$T/held")" "wrong_$x.cpp: 9 of 10 held-back tests passed"; done
[ $bad -gt 0 ] && head -30 "$T/held"
is "RPG: a sound program in free form" "$(grep '^reference_rate' "$T/held")" "reference_rate.rpgle: 10 of 10 held-back tests passed"
is "RPG: a sound program in columns" "$(grep '^reference_fixed' "$T/held")" "reference_fixed.rpgle: 10 of 10 held-back tests passed"
for x in "limit 9" "round 9" "overflow 9" "status 9"; do set -- $x; is "RPG: wrong_$1 is caught" "$(grep "^wrong_$1" "$T/held")" "wrong_$1.rpgle: $2 of 10 held-back tests passed"; done
is "a model name that is none" "$(bash "$K/run-task-trial.sh" 'x;y' | head -1)" "That is no model name: x;y"
if [ $HAVE = 1 ] && command -v python3 >/dev/null; then
  P=$((20000 + $$ % 20000)); export HOME="$T/home"
  python3 "$K/tests/mkscript.py" "$T/s.json"; python3 "$K/tests/standin.py" $P "$T/s.json" "$T/log" & S=$!; sleep 1
  printf '2\nsk-test-SECRET123\nno\nAlso test a line that is not sound.\nyes\n' | REAL_TEST_BASE=http://127.0.0.1:$P bash "$K/run-task-trial.sh" > "$T/out" 2>&1
  R="$(ls "$T"/home/Downloads/*.txt | head -1)"
  has "TR05 the first plan is shown" "Seal the plan of K1: Weak plan" "$T/out"; has "TR05 after a no, the next plan" "Seal the plan of K1: Better plan" "$T/out"
  has "TR05 the words of the no reach the agent" "Also test a line" "$T/log.asked"
  has "a wrong program fails" "1. S1 FAIL program" "$R"; has "the sound one passes" "2. S1 PASS program" "$R"; has "TR14 what could not be judged" "COULD NOT BE JUDGED: 1." "$R"
  has "the end" "RESULT: DONE" "$R"; has "held back" "10 of 10 held-back tests passed" "$R"; has "what it does not show" "one model, one job and one run" "$R"; has "a rehearsal says so" "A REHEARSAL" "$R"
  hasnt "TR04 the key is in no file of the home" SECRET123 "$T/home"; hasnt "TR04 nor on the screen" SECRET123 "$T/out"
  is "TR03 only Cornerman's tools" "$(python3 -c 'import json,sys; print(sorted({t for l in open(sys.argv[1]) for t in json.loads(l)["tools"] if not t.startswith("mcp__cornerman__")}))' "$T/log")" "[]"
  kill $S; rm -f "$T"/home/Downloads/*; python3 "$K/tests/mkscript.py" "$T/s.json" rpg; python3 "$K/tests/standin.py" $((P+2)) "$T/s.json" "$T/log3" & S=$!; sleep 1
  printf '1\nsk-test-SECRET123\nyes\n' | REAL_TEST_BASE=http://127.0.0.1:$((P+2)) bash "$K/run-task-trial.sh" > "$T/out3" 2>&1; R="$(ls "$T"/home/Downloads/*.txt | head -1)"
  has "RPG: the driver is shown" "CALL PGM(ORDERPRC)" "$T/out3"; has "RPG: the wrong one fails" "1. S1 FAIL program" "$R"; has "RPG: the sound one passes" "2. S1 PASS program" "$R"
  has "RPG: the end" "RESULT: DONE" "$R"; has "RPG: held back" "10 of 10 held-back tests passed" "$R"; has "RPG: what it does not show" "Run it on a test partition" "$R"
  kill $S; echo '[null]' > "$T/s.json"; python3 "$K/tests/standin.py" $((P+1)) "$T/s.json" "$T/log2" & S=$!; sleep 1
  printf '1\nsk-test-SECRET123\n' | REAL_TEST_BASE=http://127.0.0.1:$((P+1)) bash "$K/run-task-trial.sh" > "$T/none" 2>&1; has "no plan is no result" "NOT VALID: the model proposed no plan" "$T/none"
else echo "NOT RUN: the rehearsal needs Claude Code and python3, and one of them is not here"; fi
is "TR02 no folder stays" "$(ls -d /tmp/cornerman-task-?????? 2>/dev/null)" "$before"
echo "$n checks, $bad failed"; [ $bad = 0 ]
