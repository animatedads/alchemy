#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -z "${PHOTO_WORLD_MATHS_REXX:-}" ]; then
  : "${ALCHEMY_REPO_ROOT:?Autobuilder repository root required}"
  PHOTO_WORLD_MATHS_REXX="$ALCHEMY_REPO_ROOT/packages/oorexx_maths_v0.21/rexx"
fi
test -f "$PHOTO_WORLD_MATHS_REXX/MathsBootstrap.cls"
command -v rexx >/dev/null
rexx -v
export REXX_PATH="$ROOT/rexx:$PHOTO_WORLD_MATHS_REXX"
cd "$ROOT/tests"
count=0
for test in test_*.rex; do
  case "$test" in *macrospace*) continue;; esac
  echo "RUN $test"
  rexx "$test"
  count=$((count+1))
done
test "$count" = 20
echo 'PASS 20 native Photo World geometry regressions'
