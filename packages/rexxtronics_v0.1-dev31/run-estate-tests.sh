#!/bin/sh
# Offline qualification entry point for Alchemy Autobuild.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if ! command -v rexx >/dev/null 2>&1; then
  echo "Rexx-tronics: ooRexx executable not found on PATH" >&2
  exit 2
fi
echo "Rexx-tronics: runtime qualification"
rexx -v
echo "Rexx-tronics: core, intentions and journal tests"
sh "$HERE/run_tests.sh"
echo "Rexx-tronics: Physics boundary tests"
sh "$HERE/run_physics_tests.sh"
echo "Rexx-tronics: estate qualification PASS"
