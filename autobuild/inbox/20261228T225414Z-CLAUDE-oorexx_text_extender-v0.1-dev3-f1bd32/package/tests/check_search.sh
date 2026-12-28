#!/bin/sh
# check_search.sh - every search argument through SQL, plain and with the Db2 personality; SAID with Boston Crab.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6). Boston Crab's vocabulary is compiled here, in a copy.
pkg=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d)
b=${BOSTON_PACKAGE:-$ALCHEMY_REPO_ROOT/packages/oorexx_slam_bostoncrab_v0.88}
[ -d "$b" ] || { echo "FAIL needs $b"; exit 1; }
cp -R "$b" "$w/boston"
REXX_PATH="$REXX_PATH:$w/boston:$w/boston/wordnet"; export REXX_PATH
(cd "$w/boston" && rexx compile.rex . > "$w/compile.txt" 2>&1) || { echo "FAIL Boston Crab does not compile"; tail -5 "$w/compile.txt"; exit 1; }
fails=0
for how in sql db2; do
  mkdir "$w/$how"
  rexx "$pkg/tests/check_search.rex" "$pkg" "$w/$how" $how || fails=$((fails+1))
done
# without Boston Crab SAID is refused, and everything else still works
out=$(REXX_PATH="$pkg/src" rexx "$pkg/txsearch.rex" "$pkg/examples" '*.txt' 'SAID "the dog ran"' 2>&1)
case "$out" in *"SAID needs Boston Crab"*) echo "PASS SAID without Boston Crab says what is missing";; *) echo "FAIL without Boston Crab: $out"; fails=$((fails+1));; esac
out=$(REXX_PATH="$pkg/src" rexx "$pkg/txsearch.rex" "$pkg/examples" '*.txt' '"databases" & "clob"' 2>&1)
case "$out" in *"<<database>>"*"1 of 1 paragraphs"*) echo "PASS txsearch without a database";; *) echo "FAIL txsearch: $out"; fails=$((fails+1));; esac
rm -rf "$w"
[ $fails -eq 0 ]
