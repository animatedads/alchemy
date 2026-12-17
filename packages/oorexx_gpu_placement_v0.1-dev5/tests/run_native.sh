#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?Autobuild repository root required}"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
rexx="$(command -v rexx)"
prefix="$(dirname "$(dirname "$(readlink -f "$rexx")")")"
include="${OOREXX_INCLUDE:-$prefix/include}"
if [ ! -f "$include/oorexxapi.h" ]; then
  for d in /usr/local/include /usr/include; do
    if [ -f "$d/oorexxapi.h" ]; then include="$d"; break; fi
  done
fi
test -f "$include/oorexxapi.h"
native="$ALCHEMY_REPO_ROOT/packages/oorexx_atomic_file_v0.1-dev1/native"
"${CXX:-g++}" -I"$include" -O2 -fPIC -Wall -Wextra -Werror -shared -o "$work/librxatomicnative.so" "$native/rxatomicnative.cpp"
export LD_LIBRARY_PATH="$work${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
case "$1" in
  tests/test_native_journal.rex) "$rexx" "$1" "$work/journal" ;;
  *) "$rexx" "$@" ;;
esac
