#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${OO_ROOT:?point OO_ROOT at installed/extracted ooRexx /usr/local prefix}"
[[ -x "$OO_ROOT/bin/rexx" ]] || { echo 'ERROR ooRexx binary missing'; exit 2; }
[[ -f "$OO_ROOT/lib/librexx.so.4" ]] || { echo 'ERROR librexx.so.4 missing'; exit 2; }
export LD_LIBRARY_PATH="$OO_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
version=$("$OO_ROOT/bin/rexx" -v 2>&1 | head -1)
[[ $version == 'Open Object Rexx Version 5.3.0 r13938' ]] || { echo "ERROR interpreter must be r13938, got $version"; exit 2; }
"$OO_ROOT/bin/rexx" tests/test_evidence_service.rex
command -v g++ >/dev/null || { echo 'ERROR g++ unavailable for native API regression'; exit 2; }
mkdir -p build
trap 'rm -rf build' EXIT
(g++ -std=c++17 -O0 -shared -fPIC -I"$OO_ROOT/include" -o build/libgate.so native/gate.cpp)
cp native/gate.rex build/gate.rex
( cd build && ulimit -c 0 && timeout 30s env LD_LIBRARY_PATH="$PWD:$LD_LIBRARY_PATH" "$OO_ROOT/bin/rexx" gate.rex ) >build/native-out.txt 2>&1 || { cat build/native-out.txt; echo 'FAIL native'; exit 1; }
grep -Fxq 'immediate CheckCondition=1' build/native-out.txt
grep -Fxq 'afterGC=SURVIVED' build/native-out.txt
grep -Fxq 'SYNTAX 88.922' build/native-out.txt
printf '%s\n' 'PASS r13938 native API stale activation/GC regression'
