#!/bin/sh
# ooRexx fault injection v0.1.1 - run every check.
# Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3).
set -u
cd "$(dirname "$0")" || exit 1
if command -v rexx >/dev/null 2>&1; then
  REXX=rexx
  REXX_DIR=$(dirname "$(command -v rexx)")
  if [ -f "$REXX_DIR/socket.cls" ]; then
    REXX_PATH="$REXX_DIR${REXX_PATH:+:$REXX_PATH}"
    export REXX_PATH
  fi
elif [ -x "$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx" ]; then
  REXX="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx"
  LD_LIBRARY_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  REXX_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin${REXX_PATH:+:$REXX_PATH}"
  export LD_LIBRARY_PATH REXX_PATH
else
  echo "FAIL: no rexx interpreter found"
  exit 1
fi
cd tests || exit 1
timeout -k 5 120 "$REXX" run_tests.rex || exit 1
exec timeout -k 5 120 "$REXX" transparency_tests.rex
