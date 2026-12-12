#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
BIN="${REXX_BIN:-$(command -v rexx || true)}"
[ -n "$BIN" ] && [ -x "$BIN" ] || { echo 'FAIL no ooRexx'; exit 2; }
ver=$("$BIN" -v 2>&1 | head -1)
case "$ver" in 'Open Object Rexx Version 5.3.0 '*) : ;; *) echo "FAIL need ooRexx 5.3.0: $ver"; exit 2;; esac
echo "SPHERE_VALIDATION_INTERPRETER $ver"
export REXX_PATH="$(dirname "$BIN")${REXX_PATH:+:$REXX_PATH}"
"$BIN" tests/check_sphere.rex
