#!/bin/sh
# elf.sh - linked programs from each compiler, read by AsmElf.cls: output and exit code against this processor,
# the same end after a freeze and thaw on the way, and damaged copies.  Missing compilers are named.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")" || exit 2
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
export REXX_PATH="$PWD/../../src:$REXX_PATH"
F="-ffreestanding -nostdlib -static -fno-pic -fno-stack-protector -fno-asynchronous-unwind-tables"
gcc -O2 $F -no-pie -o "$W/native" program.c || exit 2
"$W/native" > "$W/want"; echo "exit $?" >> "$W/want"
one(){ n=$1; shift; command -v "$1" >/dev/null || { echo "$n: skipped, no $1"; return; }
  for o in -O0 -O2 -Os; do
    "$@" $o $F -o "$W/$n" program.c $L || exit 2
    rexx midway.rex "$W/$n" > "$W/got"; h=$(tail -1 "$W/got"); sed '$d' "$W/got" > "$W/out"
    if cmp -s "$W/out" "$W/want"; then echo "$n $o: MATCH, $h"; else echo "$n $o: DIFFERENT, $h"; cat "$W/out"; bad=1; fi
  done
  rexx fuzz_elf.rex "$W/$n" 500 1 || bad=1; }
L=; one x86-64 gcc -no-pie
L=-lgcc
one riscv32 riscv64-unknown-elf-gcc -march=rv32imac -mabi=ilp32 -Wl,--no-relax
one arm arm-none-eabi-gcc -mcpu=arm7tdmi -marm
one thumb arm-none-eabi-gcc -mcpu=arm7tdmi -mthumb -fomit-frame-pointer
L=
if clang --target=powerpc64-unknown-linux-gnu -x c -c -o /dev/null /dev/null 2>/dev/null && command -v ld.lld >/dev/null; then
  one ppc64 clang --target=powerpc64-unknown-linux-gnu -mabi=elfv2 -mcpu=pwr9 -msoft-float -mno-altivec -mno-vsx -fuse-ld=lld -Wl,--build-id=none
else echo "ppc64: skipped, no clang with a PowerPC target and lld"; fi
exit $bad
