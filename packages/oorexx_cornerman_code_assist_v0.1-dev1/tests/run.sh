#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sha256sum -c tests/SEAL.sha256
sha256sum -c vendor/ssc/SHA256SUMS
sha256sum -c vendor/bostoncrab/SHA256SUMS
export REXX_PATH="$PWD:$PWD/src:$PWD/vendor/ssc:$PWD/vendor/ssc/src:$PWD/vendor/bostoncrab${REXX_PATH:+:$REXX_PATH}"
rexx vendor/bostoncrab/rexx_pitfalls.rex src/CodeAssist.cls bin/code-assist.rex tests/code_assist.rex examples/resident_benchmark.rex
rexx tests/code_assist.rex
