#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
if [ -n "${REXX_HOME:-}" ]; then
  REXX="$REXX_HOME/bin/rexx"
else
  REXX=$(command -v rexx) || { echo "FAIL: ooRexx required" >&2; exit 2; }
  REXX_HOME=$(CDPATH= cd -- "$(dirname "$(readlink -f "$REXX")")/.." && pwd)
fi
[ -x "$REXX" ] && [ -f "$REXX_HOME/include/oorexxapi.h" ] || {
  echo "FAIL: matching ooRexx interpreter and C API headers required" >&2; exit 2;
}
export PATH="$REXX_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$REXX_HOME/lib:$REXX_HOME/lib64"
"$REXX" -v
CC=${CC:-cc}; CXX=${CXX:-c++}
command -v "$CC" >/dev/null; command -v "$CXX" >/dev/null; command -v python3 >/dev/null
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
mkdir "$WORK/lib" "$WORK/build" "$WORK/unrelated"
"$CC" -std=c11 -fPIC -Wall -Wextra -Werror -I"$ROOT/include" -c "$ROOT/src/cliui_ansi.c" -o "$WORK/build/cliui_ansi.o"
"$CC" -std=c11 -fPIC -Wall -Wextra -Werror -I"$ROOT/include" -c "$ROOT/src/cliui_posix.c" -o "$WORK/build/cliui_posix.o"
"$CXX" -std=c++11 -fPIC -Wall -Wextra -Werror -I"$ROOT/include" -I"$REXX_HOME/include" -c "$ROOT/src/cliui_oorexx.cpp" -o "$WORK/build/cliui_oorexx.o"
"$CXX" -shared -o "$WORK/lib/libcliui_oorexx.so" "$WORK/build/cliui_oorexx.o" "$WORK/build/cliui_ansi.o" "$WORK/build/cliui_posix.o" -L"$REXX_HOME/lib" -L"$REXX_HOME/lib64" -lrexx -lrexxapi
export LD_LIBRARY_PATH="$WORK/lib:$LD_LIBRARY_PATH"
# Use only the selected namespace, not inherited REXX_PATH or cwd.
export REXX_PATH="$ROOT/rexx:$WORK/lib:$REXX_HOME/bin"
export CLIUI_BUILD_DIR="$WORK/build"
cd "$WORK/unrelated"
sh "$ROOT/run_tests.sh"
"$REXX" "$ROOT/tests/test_ansi_binding.rex" > "$WORK/ansi.out"
grep -q 'PASS ooRexx native ANSI renderer binding' "$WORK/ansi.out"
echo 'PASS native ANSI package loaded from unrelated working directory'
python3 "$ROOT/tests/test_ansi_equivalence.py" "$REXX"
