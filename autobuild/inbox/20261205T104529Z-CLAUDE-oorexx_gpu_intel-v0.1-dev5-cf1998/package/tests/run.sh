#!/bin/sh
# run.sh REPO_ROOT - qualification for oorexx_gpu_intel 0.1-dev5.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
P=$repo/packages
gpu=$(ls -d "$P"/oorexx_gpu_v0.1-dev*/src 2>/dev/null | sort -V | tail -1 || true)
kit=$P/oorexx_gpu_provider_kit_v0.1-dev2/src
if [ -z "$gpu" ]; then echo "BLOCKED: oorexx_gpu is not in $P"; exit 1; fi
if [ ! -d "$kit" ]; then echo "BLOCKED: oorexx_gpu_provider_kit_v0.1-dev2 is not in $P"; exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$gpu:$kit:$here/src:$P/oorexx_logging_v0.7/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
rexx "$P/oorexx_slam_bostoncrab_v0.25/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/src/*.rex "$here"/bin/*.rex "$here"/tests/*.rex
rexx "$here/tests/test_intel.rex" "$work/state"
# npu_diagnose.rex: the whole ladder must compile and run on the CPU. Needs the
# ooRexx/Python bridge with OpenVINO in its Python: SKIPPED otherwise.
printf 'say .py~import("openvino")~get_version\n::requires "python.cls"\n' > "$work/ov.rex"
# A process that has loaded OpenVINO through the bridge sometimes segfaults
# while exiting (rc 139), after its work is done: judge by output, not rc.
if rexx "$work/ov.rex" 2>/dev/null | grep -q '^20[0-9][0-9]\.'; then
  rexx "$here/bin/npu_diagnose.rex" CPU "$work/diag.txt" >/dev/null 2>&1 || true
  if ! grep -q '^ *mm2cfg  *COMPILE' "$work/diag.txt"; then echo "FAIL: npu_diagnose.rex did not finish"; cat "$work/diag.txt"; exit 1; fi
  grep -E '^ +[a-z0-9]+ +(COMPILE|BUILD|INFER)' "$work/diag.txt"
  if grep -q -E '(BUILD|COMPILE|INFER) FAIL|SYNTAX' "$work/diag.txt"; then echo "FAIL: npu_diagnose.rex ladder on CPU"; exit 1; fi
  echo "PASS npu_diagnose.rex ladder compiles and runs on CPU"
  # Blob cache namespace and precision check (0.1-dev4), live on the CPU.
  rexx "$here/tests/test_worker_cache.rex" "$work/cachetest" "$(command -v rexx)"
else
  echo "SKIPPED: npu_diagnose.rex needs the ooRexx/Python bridge with OpenVINO"
  echo "SKIPPED: test_worker_cache.rex needs the ooRexx/Python bridge with OpenVINO"
fi
