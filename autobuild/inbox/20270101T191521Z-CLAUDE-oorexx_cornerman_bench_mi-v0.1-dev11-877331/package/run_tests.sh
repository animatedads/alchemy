#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Needs ooRexx and ALCHEMY_REPO_ROOT.  The MI itself: tests/tree.sh and tests/boot.sh.
here=$(cd "$(dirname "$0")" && pwd); P="$ALCHEMY_REPO_ROOT/packages"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/w"
# the kit's own REXX_PATH, from integration.json, as the MI gets it.  BENCH_PACKAGE: the bench where it is not in the estate yet
[ -n "$BENCH_PACKAGE" ] && { mkdir -p "$W/p"; ln -s "$P"/* "$W/p/"; ln -sfn "$BENCH_PACKAGE" "$W/p/$(basename "$BENCH_PACKAGE")"; P="$W/p"; }
REXX_PATH=$(sed -n 's#^ *"${REPO_ROOT}/packages/\(.*\)",*$#\1#p' "$here/integration.json" | sed "s#^#$P/#" | paste -sd: -); export REXX_PATH
LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.7/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export LD_LIBRARY_PATH
rexx "$here/tests/definition.rex" "$here" "$P" "$W/w" && echo PASS || { echo FAIL; exit 1; }
