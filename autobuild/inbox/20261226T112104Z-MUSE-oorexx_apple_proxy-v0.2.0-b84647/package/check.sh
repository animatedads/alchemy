#!/bin/sh
# Proxy Apple API v0.1.0 - run every check. Architecture: Tom Dyer.
# Code: Muse (Muse Spark 1.3).
set -u
cd "$(dirname "$0")" || exit 1
fail=0

if command -v rexx >/dev/null 2>&1; then
  REXX=rexx
elif [ -x "$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx" ]; then
  REXX="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx"
  LD_LIBRARY_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  export LD_LIBRARY_PATH
else
  echo "FAIL: no rexx interpreter found"
  exit 1
fi

"$REXX" tools/dump_surface.rex || fail=1
"$REXX" tests/test_appleproxy.rex || fail=1
"$REXX" tests/test_examples.rex || fail=1

if command -v clang >/dev/null 2>&1; then
  if clang -fsyntax-only -x objective-c -fblocks -I include -Werror \
       examples/good.m; then
    echo "clang: examples/good.m checks clean"
  else
    echo "FAIL: examples/good.m should check clean"
    fail=1
  fi
  if clang -fsyntax-only -x objective-c -fblocks -I include -Werror \
       examples/bad-selector.m 2>/dev/null; then
    echo "FAIL: examples/bad-selector.m should NOT check clean"
    fail=1
  else
    echo "clang: examples/bad-selector.m refused, as it should be"
  fi
else
  echo "clang not found; header checks skipped"
fi

if [ "$fail" -eq 0 ]; then
  echo "ALL CHECKS PASS"
else
  echo "CHECKS FAILED"
fi
exit "$fail"
