#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
# Needs ALCHEMY_REPO_ROOT (a clone of the estate) and rexx.
cd "$(dirname "$0")" || exit 2
[ -n "$ALCHEMY_REPO_ROOT" ] || { echo "FAIL ALCHEMY_REPO_ROOT is not set"; exit 2; }
P="$ALCHEMY_REPO_ROOT/packages"
for d in oorexx_rexxmas_c_interpreter_v0.6/src oorexx_asm_machine_v0.1-dev2/src oorexx_logging_v0.7/src; do
  [ -d "$P/$d" ] || { echo "FAIL $P/$d is not there"; exit 2; }
done
REXX_PATH="$PWD/src:$P/oorexx_rexxmas_c_interpreter_v0.6/src:$P/oorexx_asm_machine_v0.1-dev2/src:$P/oorexx_logging_v0.7/src"
export REXX_PATH
rexx tests/test_bench.rex && echo PASS || { echo FAIL; exit 1; }
