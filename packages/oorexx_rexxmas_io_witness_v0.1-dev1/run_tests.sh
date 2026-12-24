#!/bin/sh
set -eu
test -f "$REXXMAS_C_ROOT/src/CInterpreter.cls"
test -f "$REXXMAS_API_ROOT/ApiEnvironment.cls"
test -f "$REXXMAS_ASM_ROOT/src/AsmMachines.cls"
export REXX_PATH="$PWD:$REXXMAS_ASM_ROOT/src:$REXXMAS_API_ROOT:$REXXMAS_C_ROOT/src"
rexx test_plan.rex
python3 test_io.py --rexx "$(command -v rexx)" --jobs 4
