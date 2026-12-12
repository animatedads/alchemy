#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
R=$(printenv REXX_BIN || echo rexx)
BIN_DIR=$(dirname "$(command -v "$R")")
export REXX_PATH="$BIN_DIR:$(printenv REXX_PATH || true)"
"$R" "$ROOT/tests/verify_sphere.rex" "$ROOT"
