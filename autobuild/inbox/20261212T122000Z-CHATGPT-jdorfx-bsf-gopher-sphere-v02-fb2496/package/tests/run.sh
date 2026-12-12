#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${OO_ROOT:=/usr/local}"
export LD_LIBRARY_PATH="$OO_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$OO_ROOT/bin${REXX_PATH:+:$REXX_PATH}"
"$OO_ROOT/bin/rexx" -v 2>&1 | grep -Fxq 'Open Object Rexx Version 5.3.0 r13938' || { echo 'ERROR sphere requires r13938'; exit 2; }
"$OO_ROOT/bin/rexx" tests/check_sphere.rex
