#!/bin/sh
# The driven browser's tests. With ALCHEMY_REPO_ROOT set, also in the real Cornerman core.
set -e
me=$(cd "$(dirname "$0")/.." && pwd)
REXX="${REXX:-rexx}"; W=$(mktemp -d); trap 'kill $A 2>/dev/null; rm -rf "$W"' EXIT
P=${TEST_PORT:-18801}; : > "$W/log"
SITE=$(ls -d "$me"/../oorexx_web_transport_v*/tests/site.py | tail -1)
python3 "$SITE" $P "$W/log" >/dev/null 2>&1 & A=$!
sleep 1
"$REXX" "$me/bin/manifest.rex" check
"$REXX" "$me/bin/manifest.rex" check own
"$REXX" "$me/tests/test_searches.rex"
"$REXX" "$me/tests/test_session.rex" $P "$W/log"
: > "$W/log"; mkdir "$W/h"
"$REXX" "$me/tests/test_host.rex" "$W/h" $P "$W/log"
mkdir "$W/lost"; "$REXX" "$me/tests/test_lost.rex" "$W/lost" $P
# as root also with a user for each worker, as on a server. TEST_USERS=no leaves it out
if [ "$(id -u)" = 0 ] && [ "${TEST_USERS:-yes}" = yes ]; then
  : > "$W/log"; mkdir "$W/u"; chmod 755 "$W" "$W/u"
  "$REXX" "$me/tests/test_host.rex" "$W/u" $P "$W/log" 620000
fi
if [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  # page and JavaScript in µMIs: the grid emulator's parent class and stand-in, unchanged
  ( . "$me/tests/umi_env.sh"
    : > "$W/log"; mkdir "$W/umi"; "$REXX" "$me/tests/test_umi.rex" $P "$W/log" "$W/umi"
    : > "$W/log"; mkdir "$W/m"; "$REXX" "$me/tests/test_host.rex" "$W/m" $P "$W/log" umi )
  sh "$me/tests/run_grid.sh" "$W/grid"
  sh "$me/tests/run_core.sh" "$W/core"
  sh "$me/tests/run_core.sh" "$W/own" own
  chmod 711 "$W"; sh "$me/tests/run_proxy.sh" "$W/proxy"
fi
