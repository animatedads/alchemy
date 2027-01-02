#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
# Needs rexx and ALCHEMY_REPO_ROOT (a clone of the estate).  BENCH_C, BENCH_CPP, BENCH_OBJC, BENCH_ASM may name other copies of the engines.
cd "$(dirname "$0")" || exit 2
P="$ALCHEMY_REPO_ROOT/packages"
: "${BENCH_C:=$P/oorexx_rexxmas_c_interpreter_v0.43}"
: "${BENCH_CPP:=$P/oorexx_rexxmas_cpp_v42.16}"
: "${BENCH_OBJC:=$P/oorexx_objc_interpreter_v0.39}"
: "${BENCH_ASM:=$P/oorexx_asm_machine_v0.1-dev105}"
: "${BENCH_LOGGING:=$P/oorexx_logging_v0.7}"
BENCH_LIBS="$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1/src:$P/oorexx_crypto_v0.8.7/src"
: "${BENCH_PL1:=$P/oorexx_pl1_interpreter_v0.116}"
export BENCH_C BENCH_CPP BENCH_OBJC BENCH_ASM BENCH_PL1
for d in "$BENCH_C" "$BENCH_CPP" "$BENCH_ASM" "$BENCH_PL1" "$BENCH_LOGGING"; do [ -d "$d/src" ] || { echo "FAIL $d/src is not there"; exit 2; }; done
[ -f "$BENCH_OBJC/umi/objc_run.rex" ] || { echo "FAIL $BENCH_OBJC is not there"; exit 2; }
REXX_PATH="$PWD/src:$PWD/own:$PWD/tests:$BENCH_OBJC:$BENCH_C/src:$BENCH_CPP/src:$BENCH_ASM/src:$BENCH_PL1/src:$BENCH_LOGGING/src:$BENCH_LIBS"
export REXX_PATH
rexx tests/test_bench.rex && echo PASS || { echo FAIL; exit 1; }
