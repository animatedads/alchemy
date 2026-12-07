#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
export REXX_PATH="$ROOT/tests/fixtures:$ROOT/src:$ROOT/vendor/storage-zoning:$ROOT/core/src:$ROOT/vendor/service-descriptors/rexx"
"${REXX_BIN:-rexx}" "$ROOT/tests/test_zones.rex"
export MEMORY_FABRIC_DIR="$ROOT/core"
export SERVICE_DESCRIPTORS_DIR="$ROOT/vendor/service-descriptors"
export REXX_BIN="${REXX_BIN:-rexx}"
bash "$ROOT/tests/run_ingress.sh"
bash "$ROOT/tests/run_protected_read_bridge.sh"
