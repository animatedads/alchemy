#!/usr/bin/env bash
# Estate compatibility contract; reports actual interpreter used; never claims r13938.
set -euo pipefail
cd "$(dirname "$0")/.."
BIN="${REXX_BIN:-$(command -v rexx || true)}"
[ -n "$BIN" ] && [ -x "$BIN" ] || { echo 'FAIL ooRexx interpreter unavailable'; exit 2; }
ver=$("$BIN" -v 2>&1 | head -1)
case "$ver" in
  'Open Object Rexx Version 5.3.0 '*) : ;;
  *) echo "FAIL require ooRexx 5.3.0, found: $ver"; exit 2 ;;
esac
echo "ESTATE_INTERPRETER $ver"
"$BIN" tests/test_evidence_service.rex
echo 'PASS compatibility unit (not native-r13938 or JavaFX)'
