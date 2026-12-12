#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
REXX=${REXX:-rexx}
VERSION=$("$REXX" -v 2>&1)
printf '%s\n' "$VERSION"
grep -Fq '5.3.0 r13938' <<< "$VERSION" || { echo 'BLOCKED: expected ooRexx 5.3.0 r13938'; exit 2; }
# The caller may explicitly select the estate first-class Intention dependency.
INTENTION_SRC=${INTENTION_SRC:-$ROOT/vendor/intention}
test -f "$INTENTION_SRC/IntentionService.cls"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/mvs-intention-dev12.XXXXXXXX")
trap 'rm -rf -- "$WORK"' EXIT
export TMPDIR="$WORK"
export REXX_PATH="$ROOT/src:$INTENTION_SRC:$INTENTION_SRC/nlp"
for test in "$ROOT"/tests/*.rex; do
  echo "== $(basename "$test") =="
  "$REXX" "$test"
done
printf 'what system am I on\nfind the last failed compile for Fred\n\n' | "$REXX" "$ROOT/examples/mvs_intention.rex" ED209Z
echo 'PASS MVS Intention dev12 offline evidence qualification'
