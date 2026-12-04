#!/bin/sh
# run.sh REPO_ROOT - oorexx_gpu_provider_kit 0.1-dev2. Architecture: Tom Dyer. Code: Claude (Opus 5.5).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
P=$repo/packages
gpu=$(ls -d "$P"/oorexx_gpu_v0.1-dev*/src 2>/dev/null | sort -V | tail -1 || true)
if [ -z "$gpu" ]; then echo "BLOCKED: oorexx_gpu is not in $P"; exit 1; fi
export REXX_PATH="$gpu:$here/src:$P/oorexx_logging_v0.7/src:$P/oorexx_crypto_v0.8.3/src"
rexx "$P/oorexx_slam_bostoncrab_v0.25/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/tests/*.rex
rexx "$here/tests/test_kit.rex"
