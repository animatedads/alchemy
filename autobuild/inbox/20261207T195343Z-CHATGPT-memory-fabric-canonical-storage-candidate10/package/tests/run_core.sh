#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
export REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cp -a "$ROOT/core" "$TMP/core"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
test -f "$OOREXX_INCLUDE/oorexxapi.h"
make -C "$TMP/core/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE"
export REXX_PATH="$TMP/core/qualification/instrumentation_mesh_dev3"
bash "$TMP/core/tests/environment_test.sh"
