#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/oorexx-5.3.0-13938.ubuntu2404.x86_64.deb" >&2
  exit 2
fi
DEB="$(realpath "$1")"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
[[ "$(dpkg-deb -f "$DEB" Package)" == "oorexx" ]]
[[ "$(dpkg-deb -f "$DEB" Version)" == "5.3.0" ]]
dpkg-deb -x "$DEB" "$WORK/runtime"
REXX="$WORK/runtime/usr/local/bin/rexx"
[[ -x "$REXX" ]]
export PATH="$WORK/runtime/usr/local/bin:$PATH"
export LD_LIBRARY_PATH="$WORK/runtime/usr/local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$HERE"
"$REXX" -v | grep -Fx "Open Object Rexx Version 5.3.0 r13938"
"$REXX" "$HERE/test_scope.rex"
echo "PASS supplied ooRexx 5.3.0 r13938 scoped membership qualification"
