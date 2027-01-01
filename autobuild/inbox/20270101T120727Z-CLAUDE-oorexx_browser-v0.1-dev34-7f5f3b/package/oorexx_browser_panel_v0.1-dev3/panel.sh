#!/bin/sh
# panel.sh [address] - the terminal browser. The packages it uses lie beside this one.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
WEB_HOME=$(dirname "$here"); export WEB_HOME
. "$WEB_HOME/env.sh"
# the native panel library is made for one distribution: build it again here if it does not load
if [ ! -f "$here/ooDialog/lib/liboodnc.so" ] || ldd "$here/ooDialog/lib/liboodnc.so" 2>/dev/null | grep -q "not found"; then
  echo "building the panel library for this computer" >&2
  (cd "$here/ooDialog" && rm -f lib/liboodnc.so && make REXX_INCLUDE="${REXX_INCLUDE:-/usr/local/include}")
fi
export REXX_PATH="$here/ooDialog/rexx:$REXX_PATH" LD_LIBRARY_PATH="$here/ooDialog/lib:$LD_LIBRARY_PATH"
cd "$here"
exec "${REXX:-rexx}" "$here/panel.rex" "$@"
