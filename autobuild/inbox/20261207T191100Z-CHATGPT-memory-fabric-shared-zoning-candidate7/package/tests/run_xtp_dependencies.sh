#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ESTATE_PACKAGES:?must point at the accepted Git packages directory}"
export REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cp -a "$ESTATE_PACKAGES/oorexx_operational_degradation_planner_v0.1-dev5" "$TMP/planner"
cp -a "$ESTATE_PACKAGES/oorexx_xtp_v0.1-dev38" "$TMP/xtp"
make -C "$TMP/planner" clean all
make -C "$TMP/xtp" clean
make -C "$TMP/xtp" -j2 lib/liboorexx_xtp_native.so OOREXX_INCLUDE="$OOREXX_INCLUDE" OPERATIONAL_PLANNER_DIR="$TMP/planner"
export MEMORY_FABRIC_DIR="$ROOT/core" SERVICE_DESCRIPTORS_DIR="$ROOT/vendor/service-descriptors"
export XTP_DIR="$TMP/xtp" SOCKET_PROVIDER_DIR="$ESTATE_PACKAGES/oorexx_socket_provider" OPERATIONAL_PLANNER_DIR="$TMP/planner"
export LD_LIBRARY_PATH="$XTP_DIR/lib:${LD_LIBRARY_PATH:-}"
export REXX_PATH=""
bash "$ROOT/tests/run.sh"
bash "$ROOT/tests/test_capacity_admission.sh"
