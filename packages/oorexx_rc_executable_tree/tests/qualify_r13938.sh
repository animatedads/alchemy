#!/bin/sh
# Executed natively with user-pinned ooRexx 5.3.0 r13938 on Linux.
set -eu
if [ "$#" -ne 1 ]; then echo 'Usage: qualify_r13938.sh /path/to/oorexx-5.3.0-13938.ubuntu2404.x86_64.deb' >&2; exit 2; fi
DEB=$(realpath "$1")
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PKG=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
[ "$(dpkg-deb -f "$DEB" Package)" = 'oorexx' ]
[ "$(dpkg-deb -f "$DEB" Version)" = '5.3.0' ]
dpkg-deb -x "$DEB" "$WORK/runtime"
REXX="$WORK/runtime/usr/local/bin/rexx"
LIB="$WORK/runtime/usr/local/lib"
[ -x "$REXX" ]
export LD_LIBRARY_PATH="$LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$PKG/src:$WORK/runtime/usr/local/bin"
"$REXX" "$PKG/tests/test_projection.rex"
"$REXX" "$PKG/src/rc_to_json_v11.rex" "$PKG/fixtures/resource.rc" "$WORK/resource.json"
"$REXX" "$PKG/tests/test_parser_v11.rex" "$WORK/resource.json"
echo 'PASS r13938 native qualification; estate emulator execution remains a separate gate'