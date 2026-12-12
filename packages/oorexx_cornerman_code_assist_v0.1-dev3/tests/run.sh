#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sha256sum -c tests/SEAL.sha256
sha256sum -c tests/precision/SEAL.sha256
sha256sum -c tests/super/SEAL.sha256
sha256sum -c tests/authority/SEAL.sha256
sha256sum -c vendor/ssc/SHA256SUMS
sha256sum -c vendor/bostoncrab/SHA256SUMS
export REXX_PATH="$PWD:$PWD/src:$PWD/vendor/ssc:$PWD/vendor/ssc/src:$PWD/vendor/bostoncrab${REXX_PATH:+:$REXX_PATH}"
rexx vendor/bostoncrab/rexx_pitfalls.rex src/CodeAssist.cls src/CaFlow.cls src/CodeAssistAuthorization.cls bin/code-assist.rex tests/code_assist.rex tests/precision.rex tests/super.rex tests/authority.rex tests/zones.rex tests/with_zone_crypto.rex examples/resident_benchmark.rex
rexx tests/code_assist.rex
rexx tests/precision.rex
rexx tests/super.rex
rexx tests/authority.rex
