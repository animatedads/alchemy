#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REXX_BIN=${REXX_BIN:-rexx}
OO_REXX_INCLUDE=${OO_REXX_INCLUDE:-/usr/local/include}
CXX=${CXX:-c++}
if ! command -v "$REXX_BIN" >/dev/null 2>&1; then
  echo 'BLOCKED: ooRexx interpreter missing' >&2; exit 77
fi
if [ ! -r "$OO_REXX_INCLUDE/oorexxapi.h" ]; then
  echo 'BLOCKED: ooRexx native headers missing' >&2; exit 77
fi
if ! command -v "$CXX" >/dev/null 2>&1; then
  echo 'BLOCKED: C++ compiler missing' >&2; exit 77
fi
mkdir -p "$ROOT/.build"
"$CXX" -std=c++17 -Wall -Wextra -Werror -fPIC -shared \
  -I"$OO_REXX_INCLUDE" "$ROOT/native/dbusqual.cpp" -ldl -o "$ROOT/.build/libdbusqual.so"
# Isolated test-only lookup. A production registry must resolve native providers.
LD_LIBRARY_PATH="$ROOT/.build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
export REXX_PATH
export LD_LIBRARY_PATH
"$REXX_BIN" "$ROOT/tests/test_native_package.rex"
"$REXX_BIN" "$ROOT/tests/test_independence.rex"
"$REXX_BIN" "$ROOT/tests/test_signature.rex"
"$REXX_BIN" "$ROOT/examples/estate_job.rex"
"$REXX_BIN" "$ROOT/tests/test_grid_job.rex"
echo 'PASS 4 native ooRexx qualification fixtures (not original D-Bus binding)'
