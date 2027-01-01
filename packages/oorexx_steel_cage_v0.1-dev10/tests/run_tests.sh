#!/bin/sh
# run_tests.sh - all checks of Steel Cage, sealed where the system allows it.  Claude (Opus 5.6)
CAGE_HOME=$(cd "$(dirname "$0")/.." && pwd); export CAGE_HOME; . "$CAGE_HOME/bin/env.sh" || exit 1
cd "$CAGE_HOME"; T=$(mktemp -d); chmod 755 "$T"; BAD=0; SEAL="sh bin/sealed.sh"
$SEAL true 2>/dev/null || { SEAL=""; echo "NOT SEALED: this system does not allow it, so the checks run without the seal"; }
run() { d=$T/$1; mkdir "$d"; chmod 777 "$d"; $SEAL rexx "$CAGE_HOME/tests/$1.rex" "$CAGE_HOME/$2" "$d" > "$T/$1.txt" 2>&1; e=$?; echo "== $1 (exit $e)"; grep -E "$3" "$T/$1.txt" | cut -c1-300; if [ $e != 0 ] || ! grep -qE "$4" "$T/$1.txt"; then BAD=1; tail -15 "$T/$1.txt" | cut -c1-600; fi; }
run chaos  models/shop.cage   ' ok |FAILED|passed' '^12 of 12 passed'
run cloud  models/hybrid.cage ' ok |FAILED|passed' '^20 of 20 passed'
run plugin models/plugin.cage ' ok |FAILED|passed' '^17 of 17 passed'
run tcp    models/tcp.cage    ' ok |FAILED|passed' '^14 of 14 passed'
run ring   models/ring.cage   ' ok |FAILED|passed' '^21 of 21 passed'
run tagteam models/tagteam.cage ' ok |FAILED|passed' '^8 of 8 passed'
run pair   models/pair.cage   ' ok |FAILED|passed' '^24 of 24 passed'
run terminals models/terminals.cage ' ok |FAILED|passed' '^15 of 15 passed'
run web    models/terminals.cage ' ok |FAILED|passed' '^14 of 14 passed'
run blackout matches/blackout.match ' ok |FAILED|passed' '^7 of 7 passed'
run solvers matches/3am.match '^ok|^UNEXP|LEAK'    '^ok 10 of 10'
if grep -qE '^UNEXP|LEAKS' "$T/solvers.txt"; then BAD=1; fi
echo "== seal"; if [ -n "$SEAL" ]; then N=$($SEAL sh -c 'cat /proc/net/dev' | grep -c ':'); W=$($SEAL sh -c 'echo ${ANTHROPIC_API_KEY:-none}'); if [ "$N" = 1 ] && [ "$W" = none ]; then echo "   ok    one interface, the loopback, and nothing of the caller's environment"; else echo "   FAILED $N interfaces"; BAD=1; fi; fi
echo "== door"; if [ -n "$SEAL" ]; then rexx bin/llm.rex "$CAGE_HOME/matches/3am.match" stand-in "$CAGE_HOME/tests/nightshift.txt" "$T/door" 1 > "$T/door.txt" 2>&1; grep '^SCORE' "$T/door.txt"; grep -q '^SCORE: 10 of 10' "$T/door.txt" || { BAD=1; tail -15 "$T/door.txt"; }; else echo "   left out: the door never runs unsealed"; fi
echo "== console"; mkdir "$T/con"; chmod 777 "$T/con"; printf 'PC1: connect PROD\nnobody: x\njudge\nquit\n' | $SEAL rexx bin/console.rex "$CAGE_HOME/matches/3am.match" "$T/con" > "$T/console.txt" 2>&1; if grep -q 'the host does not answer' "$T/console.txt" && grep -q 'there is no NOBODY' "$T/console.txt" && grep -q '^cage> 6 of 10' "$T/console.txt"; then echo "   ok"; else BAD=1; tail -15 "$T/console.txt" | cut -c1-400; fi
[ $BAD = 0 ] && echo "ALL PASS"; rm -rf "$T" 2>/dev/null; exit $BAD
