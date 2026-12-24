#!/bin/sh
# run_tests.sh [witness] - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")" || exit 2
REXX_PATH="$PWD/src:$REXX_PATH"; export REXX_PATH
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
n=3; m=6
[ "$1" = witness ] && { n=30; m=60; }
echo "1 the suite"; rexx tests/test_machine.rex || bad=1
echo "2 random x86-64 instructions, run and taken back"; rexx tests/witness/random_x86.rex $n 1 "$W/x" || bad=1
echo "3 random MC68000 instructions, run and taken back"; rexx tests/witness/random_m68k.rex $m 1 "$W/m" || bad=1
if [ "$1" = witness ]; then
  echo "4 the x86-64 instructions on this processor"
  gcc -O1 -o "$W/native" tests/witness/native_x86.c && "$W/native" "$W/x" || bad=1
  echo "5 compiled C on this processor and here"; sh tests/witness/compiled.sh || bad=1
  if [ -n "$UNICORN" ]; then
    echo "6 the MC68000 instructions on QEMU"
    gcc -I"$UNICORN/include" -o "$W/qemu" tests/witness/qemu_m68k.c "$UNICORN"/lib/libunicorn.so.2 -Wl,-rpath,"$UNICORN/lib" && "$W/qemu" "$W/m" > "$W/q" || bad=1
    grep -v "QEMU defect: memory shift" "$W/q" | tail -9
  else echo "6 skipped: set UNICORN to the folder of the unicorn package (pip install unicorn) for the MC68000 witness"; fi
fi
[ $bad = 0 ] && echo PASS || echo FAIL
exit $bad
