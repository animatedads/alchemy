#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027.
# Needs rexx and ALCHEMY_REPO_ROOT (a clone of the estate).  ORPHAN_C and ORPHAN_PL1 may name other copies of the interpreters.
cd "$(dirname "$0")" || exit 2
[ -n "$ALCHEMY_REPO_ROOT" ] || { echo "FAIL ALCHEMY_REPO_ROOT is not set"; exit 2; }
P="$ALCHEMY_REPO_ROOT/packages"
: "${ORPHAN_C:=$P/oorexx_rexxmas_c_interpreter_v0.43}"
: "${ORPHAN_PL1:=$P/oorexx_pl1_interpreter_v0.118}"
export ORPHAN_C ORPHAN_PL1
for d in "$ORPHAN_C" "$ORPHAN_PL1"; do [ -d "$d/src" ] || { echo "FAIL $d/src is not there"; exit 2; }; done
REXX_PATH="$PWD/src:$ORPHAN_C/src:$ORPHAN_PL1/src"; export REXX_PATH
rexx tests/test_orphan.rex || { echo FAIL; exit 1; }
rexx bin/orphan.rex examples/wages.c --input examples/wages.in1 --bench > /dev/null 2>&1; [ $? = 1 ] || { echo "FAIL the command should end 1 with findings"; exit 1; }
rexx bin/orphan.rex examples/nothing.c > /dev/null 2>&1; [ $? = 2 ] || { echo "FAIL the command should end 2 without a source"; exit 1; }
rexx bin/orphan.rex --wrong > /dev/null 2>&1; [ $? = 2 ] || { echo "FAIL a wrong option should end 2"; exit 1; }
echo PASS
