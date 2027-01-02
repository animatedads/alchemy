#!/bin/sh
# run_page.sh [PORT] [FOLDER] - the bench with its page on your own computer.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
# Needs ooRexx and ALCHEMY_REPO_ROOT, the clone of the estate.  Open the address that it prints.
here=$(cd "$(dirname "$0")" && pwd); P="$ALCHEMY_REPO_ROOT/packages"
: "${BENCH_C:=$P/oorexx_rexxmas_c_interpreter_v0.43}"
: "${BENCH_CPP:=$P/oorexx_rexxmas_cpp_v42.16}"
: "${BENCH_OBJC:=$P/oorexx_objc_interpreter_v0.39}"
: "${BENCH_ASM:=$P/oorexx_asm_machine_v0.1-dev105}"
: "${BENCH_PL1:=$P/oorexx_pl1_interpreter_v0.116}"
: "${BENCH_LOGGING:=$P/oorexx_logging_v0.7}"
BENCH_LIBS="$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1/src:$P/oorexx_crypto_v0.8.7/src"
for d in "$BENCH_C" "$BENCH_CPP" "$BENCH_OBJC" "$BENCH_ASM" "$BENCH_PL1" "$BENCH_LOGGING"; do [ -d "$d" ] || { echo "$d is not there: set ALCHEMY_REPO_ROOT"; exit 2; }; done
export REXX_PATH="$here/src:$here/own:$BENCH_OBJC:$BENCH_C/src:$BENCH_CPP/src:$BENCH_ASM/src:$BENCH_PL1/src:$BENCH_LOGGING/src:$BENCH_LIBS${REXX_PATH:+:$REXX_PATH}"
exec rexx "$here/tools/bench_page.rex" "$@"
