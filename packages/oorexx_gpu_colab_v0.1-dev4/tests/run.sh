#!/bin/sh
# run.sh REPO_ROOT [WORKER_REXX] - qualification for oorexx_gpu_colab 0.1-dev4.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# WORKER_REXX defaults to the rexx on PATH. The bridge tests (real colab_cli stop;
# the LIVE path end to end with only Google stood in) need an ooRexx r13704+ with
# the ooRexx/Python bridge and google-colab-cli: SKIPPED otherwise. They never
# contact Colab: HOME is a scratch directory and Google's client is replaced.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
workerRexx=${2:-rexx}
P=$repo/packages
gpu=$(ls -d "$P"/oorexx_gpu_v0.1-dev*/src 2>/dev/null | sort -V | tail -1 || true)
kit=$P/oorexx_gpu_provider_kit_v0.1-dev1/src
if [ -z "$gpu" ]; then echo "BLOCKED: oorexx_gpu is not in $P"; exit 1; fi
if [ ! -d "$kit" ]; then echo "BLOCKED: oorexx_gpu_provider_kit_v0.1-dev1 is not in $P"; exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$gpu:$kit:$here/src:$P/oorexx_logging_v0.7/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
rexx "$P/oorexx_slam_bostoncrab_v0.25/tests/rexx_pitfalls.rex" "$here"/src/ColabGpuProvider.cls "$here"/src/ColabSessionControl.cls "$here"/src/ColabWorkerKit.cls "$here"/src/ColabFixtures.cls "$here"/src/ColabGpu.cls "$here"/src/ColabKernel.cls "$here"/bin/*.rex "$here"/tests/test_provider.rex "$here"/tests/test_release_library.rex "$here"/tests/test_live_standin.rex
rexx "$here/tests/test_colab.rex"
rexx "$here/tests/test_provider.rex" "$work/provider" "$workerRexx"
printf 'say .py~import("colab_cli.common")~getattr("__name__")\n::requires "python.cls"\n' > "$work/b.rex"
if "$workerRexx" "$work/b.rex" >/dev/null 2>&1; then
  "$workerRexx" "$here/tests/test_release_library.rex"
  acct=$work/standin
  mkdir -p "$acct/home/.config/colab-cli" "$acct/account"
  # HOME moves to a scratch directory so the real colab-cli config is never
  # touched; PYTHONUSERBASE keeps the real user site, where google-colab-cli
  # may be installed with pip --user (it is on Tom's PC). 0.1-dev4.
  PYTHONUSERBASE="${PYTHONUSERBASE:-$HOME/.local}" \
  HOME="$acct/home" REXX_GPU_COLAB_STANDIN="$acct/account" PYTHONPATH="$here/tests/standin" \
    "$workerRexx" "$here/tests/test_live_standin.rex" "$work/live" "$(command -v "$workerRexx")"
else
  echo "SKIPPED: test_release_library.rex and test_live_standin.rex need ooRexx r13704+ with the ooRexx/Python bridge and google-colab-cli"
fi
