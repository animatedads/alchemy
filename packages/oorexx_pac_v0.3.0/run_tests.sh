#!/bin/sh
# Tests of pac.cls. Architecture: Tom Dyer. Code: Claude (Sonnet 5.6).
# pac.cls raises error 48.7, known from ooRexx r14501. On an older interpreter
# the tests run a temporary copy in which only that number is 93.900.
set -u
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
cp "$here/pac.cls" "$here/pacdemo.rex" "$work/"
cp -R "$here/tests" "$work/tests"
if rexx "$work/tests/probe.rex"; then
  echo "interpreter knows 48.7: pac.cls tested as it is"
else
  echo "interpreter older than r14501: testing a copy with 93.900 for 48.7"
  sed -i 's/48\.7/93.900/g' "$work/pac.cls" "$work/tests/lib.cls"
fi
REXX_PATH="$work${REXX_PATH:+:$REXX_PATH}"; export REXX_PATH
cd "$work" || exit 1
bad=0
run() { n=$1; shift; echo "start $n"; "$@" || { echo "FAILED $n"; bad=1; }; }
run demo rexx "$work/pacdemo.rex"
run cases rexx "$work/tests/cases.rex"
run expr1 rexx "$work/tests/expr.rex" expr1.tsv
run expr2 rexx "$work/tests/expr.rex" expr2.tsv
run shexp rexx "$work/tests/expr.rex" shexp.tsv
run programs rexx "$work/tests/prog.rex"
run hostile rexx "$work/tests/hostile.rex"
[ $bad = 0 ] && echo GREEN || echo RED
exit $bad
