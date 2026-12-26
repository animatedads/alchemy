#!/bin/sh
# Run the fault injection tests.  Finds ooRexx on PATH, or the
# extracted 5.3.0 in ~/workspace/tools, and puts its .cls directory
# on REXX_PATH so socket.cls is findable.
set -e
cd "$(dirname "$0")"
if command -v rexx >/dev/null 2>&1; then
  REXX=rexx
else
  REXX="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx"
  LD_LIBRARY_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  REXX_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin${REXX_PATH:+:$REXX_PATH}"
  export LD_LIBRARY_PATH REXX_PATH
fi
exec timeout -k 5 60 "$REXX" run_tests.rex
