#!/bin/sh
# run.sh REPO_ROOT [WORKER_REXX] - qualification for oorexx_gpu_placement 0.1-dev2.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# FIXTURE Colab providers only: no network, no GPU, runs on r13196.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
workerRexx=${2:-rexx}
P=$repo/packages
for d in oorexx_gpu_v0.1-dev2 oorexx_gpu_provider_kit_v0.1-dev2 oorexx_gpu_colab_v0.1-dev4; do
  if [ ! -d "$P/$d" ]; then echo "BLOCKED: $d is not in $P"; exit 1; fi
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$here/src:$P/oorexx_gpu_v0.1-dev2/src:$P/oorexx_gpu_provider_kit_v0.1-dev2/src:$P/oorexx_gpu_colab_v0.1-dev4/src:$P/oorexx_logging_v0.7/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
rexx "$P/oorexx_slam_bostoncrab_v0.25/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/tests/*.rex
rexx "$here/tests/test_placement.rex" "$work/t" "$(command -v "$workerRexx")"
