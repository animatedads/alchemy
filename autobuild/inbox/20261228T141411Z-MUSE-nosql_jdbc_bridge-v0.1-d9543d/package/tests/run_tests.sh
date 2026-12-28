#!/bin/sh
# nosql-jdbc v0.1 test runner. Architecture: Tom Dyer.
# Finds ooRexx ($REXX, estate-local build, then PATH), puts src/ and
# the interpreter's class-library dir on REXX_PATH, runs the suite in
# a fresh temp dir.  Exit code = number of failures.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

if [ -n "${REXX:-}" ]; then
  rexx=$REXX
elif [ -x "$HOME/workspace/oorexx-local/bin/rexx" ]; then
  rexx=$HOME/workspace/oorexx-local/bin/rexx
else
  rexx=$(command -v rexx)
fi
rexx_bin=$(dirname -- "$rexx")

# Preserve any caller REXX_PATH (estate dependency packages for the
# DB2 personality engine live there); src/ must come first.
REXX_PATH="$here/src:$rexx_bin${REXX_PATH:+:$REXX_PATH}"
export REXX_PATH

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo "rexx: $rexx"
echo "REXX_PATH: $REXX_PATH"
"$rexx" "$here/tests/run_tests.rex" "$work"
