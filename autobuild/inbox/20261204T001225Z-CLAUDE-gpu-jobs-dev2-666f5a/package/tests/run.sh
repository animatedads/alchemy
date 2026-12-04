#!/bin/sh
# run.sh REPO_ROOT [WORKER_REXX] - qualification for oorexx_gpu_jobs 0.1-dev2.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# Always: lint and test_job.rex (no accelerator). With the ooRexx/Python bridge
# (WORKER_REXX, default the rexx on PATH):
#   - the job on this host's Intel AMX engine, when it has one (else SKIPPED);
#   - the job through the Colab provider with Google stood in (no Colab contact);
#   - auto: GpuPlacement over [local Intel, included Colab stand-in], EXACT, and
#     again committed to the Storage Fabric (ChatGPT's oorexx_gpu_storage).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
workerRexx=${2:-rexx}
P=$repo/packages
SF=$P/oorexx_storage_fabric_v0.1-dev23-precision1
for d in oorexx_gpu_v0.1-dev2 oorexx_gpu_provider_kit_v0.1-dev1 oorexx_gpu_intel_v0.1-dev3 oorexx_gpu_colab_v0.1-dev4 oorexx_gpu_placement_v0.1-dev1 oorexx_gpu_storage_v0.1-dev1 oorexx_storage_fabric_v0.1-dev23-precision1; do
  if [ ! -d "$P/$d" ]; then echo "BLOCKED: $d is not in $P"; exit 1; fi
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$here/src:$P/oorexx_gpu_v0.1-dev2/src:$P/oorexx_gpu_provider_kit_v0.1-dev1/src:$P/oorexx_gpu_intel_v0.1-dev3/src:$P/oorexx_gpu_colab_v0.1-dev4/src:$P/oorexx_gpu_placement_v0.1-dev1/src:$P/oorexx_gpu_storage_v0.1-dev1/src:$P/oorexx_logging_v0.7/src:$P/oorexx_crypto_v0.8.3/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SF:$SF/src"
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$P/oorexx_foreign_runtime_v0.22.6/build"
rexx "$P/oorexx_slam_bostoncrab_v0.25/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/bin/*.rex "$here"/tests/*.rex
rexx "$here/tests/test_job.rex" "$work/unit" "$(command -v "$workerRexx")"
job="$here/bin/matmul_job.rex"
wr=$(command -v "$workerRexx")
# Intel: a process that has loaded OpenVINO may segfault while exiting, after
# its work: judge by output.
printf 'say .py~import("openvino")~get_version\n::requires "python.cls"\n' > "$work/ov.rex"
if sh -c "\"$workerRexx\" \"$work/ov.rex\"" 2>/dev/null | grep -q '^20[0-9][0-9]\.'; then
  printf 'state_dir %s/intel\nworker_rexx %s\n' "$work" "$wr" > "$work/intel.conf"
  if rexx "$job" intel "$work/intel.conf" "$work/amx.txt" BF16 INTEL_AMX 32x24x16 > "$work/amx.out" 2>&1; then
    grep -E '^(verification|KERNEL|DEVICE_NAME) ' "$work/amx.txt"
    echo "PASS matmul_job on Intel AMX: every value equals ooRexx's arithmetic"
  elif grep -q 'NO_ELIGIBLE_ACCELERATOR' "$work/amx.txt" 2>/dev/null; then
    echo "SKIPPED: matmul_job on Intel AMX: this host has no AMX engine"
  else
    cat "$work/amx.out"; echo "FAIL: matmul_job on Intel AMX"; exit 1
  fi
else
  echo "SKIPPED: matmul_job on Intel needs the ooRexx/Python bridge with OpenVINO"
fi
# Colab, with Google stood in (oorexx_gpu_colab's tests/standin): never contacts Colab.
printf 'say .py~import("colab_cli.common")~getattr("__name__")\n::requires "python.cls"\n' > "$work/c.rex"
if "$workerRexx" "$work/c.rex" >/dev/null 2>&1; then
  acct=$work/standin
  mkdir -p "$acct/home/.config/colab-cli" "$acct/account"
  printf 'state_dir %s/colab\nworker_rexx %s\n' "$work" "$wr" > "$work/colab.conf"
  if PYTHONUSERBASE="${PYTHONUSERBASE:-$HOME/.local}" HOME="$acct/home" REXX_GPU_COLAB_STANDIN="$acct/account" \
     PYTHONPATH="$P/oorexx_gpu_colab_v0.1-dev4/tests/standin" \
     "$workerRexx" "$job" colab "$work/colab.conf" "$work/colab.txt" EXACT T4 17x31x9 > "$work/colab.out" 2>&1; then
    grep -E '^(verification|DEVICE_NAME|RELEASE_CONFIRMED) ' "$work/colab.txt"
    echo "PASS matmul_job through the Colab provider (stand-in VM): every value equals ooRexx's arithmetic, session released"
  else
    cat "$work/colab.out"; echo "FAIL: matmul_job through the Colab provider (stand-in VM)"; exit 1
  fi
  # auto: placement over local Intel and the Colab stand-in; EXACT, then EXACT committed to the Fabric.
  printf 'state_dir %s/intel-auto\nworker_rexx %s\n' "$work" "$wr" > "$work/intel-auto.conf"
  printf 'state_dir %s/colab-auto\nworker_rexx %s\n' "$work" "$wr" > "$work/colab-auto.conf"
  printf 'state_dir %s/placement\nlocal intel %s/intel-auto.conf\nincluded colab %s/colab-auto.conf\n' "$work" "$work" "$work" > "$work/providers.txt"
  mkdir -p "$work/fabric/authority" "$work/fabric/objects"
  printf 'authority_root %s/fabric/authority\nobject_root %s/fabric/objects\nnode autobuild\nvendor test\nsite local\nsafety SAFE\n' "$work" "$work" > "$work/store.conf"
  for run in plain store; do
    extra=""
    [ "$run" = store ] && extra="store=$work/store.conf"
    if PYTHONUSERBASE="${PYTHONUSERBASE:-$HOME/.local}" HOME="$acct/home" REXX_GPU_COLAB_STANDIN="$acct/account" \
       PYTHONPATH="$P/oorexx_gpu_colab_v0.1-dev4/tests/standin" \
       "$workerRexx" "$job" auto "$work/providers.txt" "$work/auto-$run.txt" EXACT ANY 32x24x16 auto-$run $extra > "$work/auto-$run.out" 2>&1; then
      grep -E '^(verification|PLACED_ON|PLACEMENT_ATTEMPT|STORAGE_FABRIC) ' "$work/auto-$run.txt"
      if [ "$run" = store ] && ! grep -q '^STORAGE_FABRIC  *BOUND' "$work/auto-$run.txt"; then echo "FAIL: auto with store= did not bind the Fabric"; exit 1; fi
      echo "PASS matmul_job auto ($run): placed, every value equals ooRexx's arithmetic"
    else
      cat "$work/auto-$run.out"; echo "FAIL: matmul_job auto ($run)"; exit 1
    fi
  done
else
  echo "SKIPPED: matmul_job through Colab needs the ooRexx/Python bridge and google-colab-cli"
fi
