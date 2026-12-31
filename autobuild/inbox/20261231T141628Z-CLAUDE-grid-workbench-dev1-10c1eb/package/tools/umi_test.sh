#!/bin/bash
# umi_test.sh EMULATOR_FOLDER BUNDLES_FOLDER TEST.rex [ARGS] -- one µMI test of the grid emulator, without the whole suite.  Claude (Opus 5.6)
#   . env.sh first.  For example: umi_test.sh $P/rexxos_grid_emulator_v0.1-dev70 $P/rexxos_umi_guest_bundles_v0.1-dev9 unit_umi_big.rex
#   The first run with a bundles folder makes the start images (a minute).
set -euo pipefail; ulimit -c 0; : "${BENCH:?. env.sh first}"; PKG=$(cd "$1" && pwd); UB=$(cd "$2" && pwd); T=$3; shift 3
P=${REPO_ROOT:?}/packages; R=$BUNDLE/runtime/oorexx; W=$BENCH/umi; mkdir -p "$W/work"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native:$R/lib"
export REXX_PATH="$PKG/bin:$PKG/carrier/kit:$PKG/src:$P/rexxos_umi_ga_v0.1-dev2.1/rexx:$P/oorexx_xtp_v0.1-dev38/rexx:$P/oorexx_socket_provider/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev13/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev14/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/single_time_service_v0.10.1/src:$R/bin"
K=$(cd "$UB" && sha256sum SHA256SUMS | cut -c1-12); B=$W/bundles-$K; [ -d "$B" ] || { echo "make the start images from $(basename "$UB")"; rexx "$UB/bin/umi-bundles.rex" "$B.new" >"$W/bundles.log" 2>&1 || { tail -5 "$W/bundles.log"; exit 1; }; mv "$B.new" "$B"; }
export GRID_XTP_NATIVE_DIR=$W/xtp; X=$(bash "$PKG/bin/grid-xtp-native"); export LD_LIBRARY_PATH=$X:$LD_LIBRARY_PATH
for g in BANK JAVA PYTHON RUST GA CREXX; do export "GRID_UMI_${g}_BUNDLE=$B/$(echo $g | tr A-Z a-z)"; done
export GRID_UMI_GUEST=bank GRID_UMI_QEMU=$UB/qemu-umi/qemu-umi GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS=$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin GRID_REXX=$R/bin/rexx
rm -rf "$W/work/x"; exec rexx "$PKG/tests/$T" "$W/work/x" "$@"
