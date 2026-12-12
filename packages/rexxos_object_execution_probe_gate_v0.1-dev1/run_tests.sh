#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
P=$(pwd)
BASE="$ALCHEMY_REPO_ROOT/packages/rexxos_object_execution_v0.2-dev5"
test "$(git hash-object "$BASE/src/Manager.cls")" = 5016bdb1b89f0c419668191a20bb1f1932f789f0
W=$(mktemp -d)
trap 'rm -rf -- "$W"' EXIT
mkdir "$W/base" "$W/candidate"
cp -R "$BASE/src" "$W/base/src"
cp -R "$BASE/src" "$W/candidate/src"
cd "$W/candidate"
patch -p1 < "$P/manager-review.patch"
test "$(git hash-object src/Manager.cls)" = 0d3c494a2e7286e736cb72bb5bb456149b4a44b4
cd "$P"
rexx -v
set +e
rexx probe/run_probe.rex "$W/base/src" "$P/probe" "$W/negative" > "$W/negative.log" 2>&1
status=$?
set -e
cat "$W/negative.log"
test "$status" -eq 1
grep -F 'JOB_FAILURE' "$W/negative.log" | grep -F 'CAPABILITY_PROBE_TIMEOUT Node1'
grep -Fx 'SUBMIT_EXIT 1' "$W/negative.log"
grep -Fx 'SPARE_PROMOTED 0' "$W/negative.log"
test ! -e "$W/negative/fabric/result"
rexx probe/run_probe.rex "$W/candidate/src" "$P/probe" "$W/positive"
rexx audit.rex "$W/positive/submit/log" "$W/positive/Node1/log" "$W/positive/Node2/log" "$W/positive/Node3/log"
rexx "$BASE/tests/homing/qualify.rex" "$W/candidate/src" "$BASE/tests/homing" "$W/homing"
echo 'PASS pinned dev5 negative control, corrected probe, exact evidence oracle and homing'
