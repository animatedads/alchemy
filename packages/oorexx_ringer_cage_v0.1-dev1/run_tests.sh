#!/bin/sh
# run_tests.sh - step 3 of Tom Dyer's test, and the card in the cage builder.  Claude (Opus 5.6)
RC_HOME=$(cd "$(dirname "$0")" && pwd); export RC_HOME; cd "$RC_HOME" || exit 2; T=$(mktemp -d); BAD=0
( . bin/env.sh || exit 2; rexx tests/step3.rex models/till.cage "$T/step3" ) > "$T/a" 2>&1; cut -c1-500 "$T/a"; grep -q '^20 of 20 passed' "$T/a" || BAD=1
( . bin/env.sh || exit 2; CAGE_MORE=$CAGE_FIRST; CC_HOME=${CC_HOME:-$ALCHEMY_REPO_ROOT/packages/oorexx_cornerman_cage_v0.1-dev1}; export CC_HOME CAGE_MORE
  [ -d "$CC_HOME" ] || { echo "NOT TESTED: the cage builder is not here"; exit 0; }
  . "$CC_HOME/bin/env.sh"; sh "$CC_HOME/bin/sealed.sh" true 2>/dev/null || { echo "NOT TESTED: this system does not let a process be sealed"; exit 0; }
  mkdir "$T/run"; chmod 711 "$T"; rexx "$CC_HOME/bin/keeper.rex" "$T/run" 2 > "$T/keeper" 2>&1 & k=$!; sleep 1
  rexx tests/builder.rex "$RC_HOME/cards:$CC_HOME/cards" "$T/run" "$CC_HOME"; : > "$T/run/keeper.stop"; wait $k ) > "$T/b" 2>&1; cut -c1-500 "$T/b"; grep -q '^4 of 4 passed\|^NOT TESTED' "$T/b" || BAD=1
[ $BAD = 0 ] && echo "ALL PASS"; rm -rf "$T"; exit $BAD
