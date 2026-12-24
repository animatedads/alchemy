#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Needs rexx and ALCHEMY_REPO_ROOT.
cd "$(dirname "$0")" || exit 2
P="$ALCHEMY_REPO_ROOT/packages"
for d in oorexx_rexxmas_witness_v0.2 oorexx_logging_v0.7/src; do [ -d "$P/$d" ] || { echo "FAIL $P/$d is not there"; exit 2; }; done
REXX_PATH="$PWD/src:$P/oorexx_rexxmas_witness_v0.2:$P/oorexx_logging_v0.7/src"; export REXX_PATH
rexx tests/test_gate.rex && echo PASS || { echo FAIL; exit 1; }
